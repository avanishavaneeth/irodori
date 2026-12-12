#!/usr/bin/env bash
# wallpaper-next.sh: set a wallpaper, then regenerate the theme from it.
#
#   wallpaper-next.sh                 next wallpaper in the folder
#   wallpaper-next.sh --prev          previous wallpaper
#   wallpaper-next.sh --random        a random one (never the current one)
#   wallpaper-next.sh /path/img.jpg   that wallpaper (what the picker calls)
#   wallpaper-next.sh /path/img.jpg '#rrggbb'
#                                     that wallpaper, but build the theme from
#                                     this colour (picker: 1/2/3)
#   wallpaper-next.sh /path/img.jpg '#rrggbb' dark|accent|light
#                                     also sets the theme mode: dark -> dark,
#                                     accent -> smart, light -> light
#
# Stills use xwww (a fork of awww with 30 transitions) when it is installed,
# and fall back to awww otherwise.

set -euo pipefail

# Hyprland does not always put ~/.local/bin on PATH (xwww lives there)
export PATH="$HOME/.local/bin:$PATH"

# ───────────── Settings ─────────────
SRC_DIR="$HOME/Pictures/wallpapers"
STATE_DIR="$HOME/.local/state/hypr-wallpaper"
CACHE_DIR="$HOME/.cache/hypr-wallpaper"
MATUGEN_SCHEME="scheme-vibrant"
MATUGEN_MODE="smart"
# When a colour is picked in the picker (keys 1/2/3 or a click) the theme MODE
# follows the pick:
#   1  dark   -> MODE_DARK   (dark theme, deep and rich)
#   2  accent -> MODE_ACCENT (smart, as for an automatic change)
#   3  light  -> MODE_LIGHT  (light theme, soft pastel)
MODE_DARK="dark"
MODE_ACCENT="$MATUGEN_MODE"
MODE_LIGHT="light"
# Matugen takes its tint from how colourful the seed is, and a near-black or
# near-white colour has almost none, so the theme would come out grey. For the
# dark and light picks the hue is kept and the seed gets enough colour strength.
SEED_GREY_BELOW="0.015"       # saturation (0-1): under this there is no hue to keep
SEED_DARK_SAT="0.60"          # colour strength given to the dark pick
SEED_LIGHT_SAT="0.35"         # colour strength given to the light pick

# Wallpaper setter: "auto" (xwww if installed, else awww), "xwww" or "awww"
WP_BACKEND="auto"

# Transition lists (the picked backend decides which one is used)
TRANSITIONS_XWWW=(
    outer center top bottom left right wipe wave grow any fade
    dissolve zoom pixelate blinds spiral static parallax parallax-left parallax-right parallax-invert melt shatter
    ink paint contagion 
)
TRANSITIONS_AWWW=(outer center top bottom left right wipe wave grow any fade)

# "cycle" goes through the list in order, "random" picks one each time
TRANSITION_MODE="cycle"
TRANSITION_FPS=60
TRANSITION_DURATION=1.5

# Easing curves, one picked at random per change
BEZIERS=(".42,0,.58,1" ".43,1.19,1,.4" ".25,.1,.25,1" ".7,0,.3,1")

# Still copy of the current wallpaper for other widgets. Set to "" to turn it off.
WALL_LINK="$HOME/.cache/wallpaper-current"

TRANS_FILE="$STATE_DIR/transition"
CURRENT_FILE="$STATE_DIR/current"
MPV_PID_FILE="$STATE_DIR/mpvpaper.pid"
LOCK_FILE="$STATE_DIR/lock"

# Optional explicit path to your spicetify refresh script
SPICETIFY_SCRIPT="$HOME/.config/matugen/scripts/spicetify-refresh.sh"

# ───────────── Helpers ─────────────
USER=${USER:-$(id -un)}
have() { command -v "$1" >/dev/null 2>&1; }
warn() { echo "warning: $*" >&2; }
die() {
    echo "error: $*" >&2
    have notify-send && notify-send -u low -i dialog-error "Wallpaper" "$*" || true
    exit 1
}

read_counter() {
    local v=0
    [[ -f "$1" ]] && v=$(<"$1")
    [[ "$v" =~ ^[0-9]+$ ]] || v=0
    echo "$v"
}

# ───────────── Pick the wallpaper setter ─────────────
WP=""
WP_DAEMON=""
OTHER_DAEMON=""
TRANSITIONS=()

pick_backend() {
    case "$WP_BACKEND" in
        xwww) have xwww || die "xwww is not installed" ; WP=xwww ;;
        awww) have awww || die "awww is not installed" ; WP=awww ;;
        auto)
            if   have xwww; then WP=xwww
            elif have awww; then WP=awww
            else die "neither xwww nor awww is installed"
            fi
            ;;
        *) die "WP_BACKEND must be auto, xwww or awww" ;;
    esac

    if [[ "$WP" == xwww ]]; then
        WP_DAEMON=xwww-daemon
        OTHER_DAEMON=awww-daemon
        TRANSITIONS=("${TRANSITIONS_XWWW[@]}")
    else
        WP_DAEMON=awww-daemon
        OTHER_DAEMON=xwww-daemon
        TRANSITIONS=("${TRANSITIONS_AWWW[@]}")
    fi
}

mkdir -p "$STATE_DIR" "$CACHE_DIR"

# ───────────── Locking ─────────────
LOCK_PID="$LOCK_FILE.pid"
for _ in {1..50}; do
    if ( set -o noclobber; echo $$ > "$LOCK_PID" ) 2>/dev/null; then break; fi
    holder=$(cat "$LOCK_PID" 2>/dev/null || true)
    if [[ ! "$holder" =~ ^[0-9]+$ ]] || ! kill -0 "$holder" 2>/dev/null; then
        rm -f "$LOCK_PID"
        continue
    fi
    sleep 0.2
done
[[ "$(cat "$LOCK_PID" 2>/dev/null || true)" == "$$" ]] \
    || die "another wallpaper change is still running"
trap 'rm -f "$LOCK_PID"' EXIT

have matugen || die "matugen is not installed"

# ───────────── Choose the wallpaper ─────────────
WALLS=()
list_wallpapers() {
    [[ -d "$SRC_DIR" ]] || die "wallpaper folder not found: $SRC_DIR"
    mapfile -d '' WALLS < <(
        find "$SRC_DIR" -maxdepth 1 -type f \
            \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
            -o -iname '*.webp' -o -iname '*.gif' \
            -o -iname '*.mp4' -o -iname '*.webm' \) -print0 \
            | sort -z | xargs -0 -r realpath -z --
    )
    (( ${#WALLS[@]} > 0 )) || die "no supported wallpapers in $SRC_DIR"
}

current_index() {
    local cur="" i
    [[ -f "$CURRENT_FILE" ]] && cur=$(<"$CURRENT_FILE")
    for i in "${!WALLS[@]}"; do
        if [[ "${WALLS[i]}" == "$cur" ]]; then
            echo "$i"
            return
        fi
    done
    echo -1
}

choose_wallpaper() {
    local arg=${1:-} n idx
    case "$arg" in
        ""|--next|--prev|--random)
            list_wallpapers
            n=${#WALLS[@]}
            idx=$(current_index)
            case "$arg" in
                --prev)   (( idx < 0 )) && idx=0 ; echo "${WALLS[(idx - 1 + n) % n]}" ;;
                --random)
                    if (( n == 1 )); then echo "${WALLS[0]}"; return; fi
                    local pick=$idx
                    while (( pick == idx )); do pick=$(( RANDOM % n )); done
                    echo "${WALLS[pick]}"
                    ;;
                *)        echo "${WALLS[(idx + 1) % n]}" ;;
            esac
            ;;
        -*) die "unknown option: $arg" ;;
        *)
            [[ -f "$arg" ]] || die "wallpaper not found: $arg"
            realpath -- "$arg"
            ;;
    esac
}

# ───────────── Stop dynamic wallpaper ─────────────
stop_dynamic() {
    local old=""
    [[ -f "$MPV_PID_FILE" ]] && old=$(<"$MPV_PID_FILE")
    [[ "$old" =~ ^[0-9]+$ ]] && kill "$old" 2>/dev/null || true
    pkill -u "$USER" -x mpvpaper 2>/dev/null || true
    rm -f "$MPV_PID_FILE"
}

# ───────────── Apply: Still (xwww / awww) ─────────────
ensure_daemon() {
    # A daemon left over from the other backend would draw its own layer,
    # so stop it first.
    pkill -u "$USER" -x "$OTHER_DAEMON" 2>/dev/null || true

    "$WP" query >/dev/null 2>&1 && return

    "$WP_DAEMON" >/dev/null 2>&1 &
    disown
    for _ in {1..25}; do
        "$WP" query >/dev/null 2>&1 && return
        sleep 0.2
    done
    die "$WP_DAEMON did not start"
}

pick_transition() {
    local n
    if [[ "$TRANSITION_MODE" == random ]]; then
        echo "${TRANSITIONS[RANDOM % ${#TRANSITIONS[@]}]}"
        return
    fi
    n=$(read_counter "$TRANS_FILE")
    echo $(( (n + 1) % ${#TRANSITIONS[@]} )) > "$TRANS_FILE"
    echo "${TRANSITIONS[n % ${#TRANSITIONS[@]}]}"
}

set_static() {
    ensure_daemon

    local transition
    transition=$(pick_transition)

    local args=(
        --transition-type "$transition"
        --transition-fps "$TRANSITION_FPS"
        --transition-duration "$TRANSITION_DURATION"
        --transition-bezier "${BEZIERS[RANDOM % ${#BEZIERS[@]}]}"
    )

    case "$transition" in
        wipe|wave)
            args+=(--transition-angle $(( (RANDOM % 8) * 45 )))
            ;;
        grow|outer|zoom|clock|ripple|spiral)
            args+=(--transition-pos "0.$(( RANDOM % 9 + 1 )),0.$(( RANDOM % 9 + 1 ))")
            ;;
        simple)
            # simple ignores duration; its default step (2) is very slow
            args+=(--transition-step 30)
            ;;
    esac

    "$WP" img "$1" "${args[@]}"

    stop_dynamic
}

# ───────────── Apply: Dynamic (mpvpaper) ─────────────
set_dynamic() {
    have mpvpaper || die "mpvpaper is not installed (needed for gif/mp4/webm)"

    local old=""
    [[ -f "$MPV_PID_FILE" ]] && old=$(<"$MPV_PID_FILE")

    nohup mpvpaper -o "no-audio --loop-file=inf" ALL "$1" \
        > "$CACHE_DIR/mpvpaper.log" 2>&1 </dev/null &
    local new=$!
    disown
    echo "$new" > "$MPV_PID_FILE"

    sleep 0.6
    kill -0 "$new" 2>/dev/null \
        || die "mpvpaper exited right away (see $CACHE_DIR/mpvpaper.log)"

    [[ "$old" =~ ^[0-9]+$ && "$old" != "$new" ]] && kill "$old" 2>/dev/null || true

    local p
    while read -r p; do
        [[ "$p" != "$new" ]] && kill "$p" 2>/dev/null || true
    done < <(pgrep -u "$USER" -x mpvpaper || true)

    "$WP" clear 2>/dev/null || true
}
# ───────────── Theme & Refresh ─────────────
reload_all() {
    # Everything reloads at the same moment, in parallel
    pkill -u "$USER" -USR2 waybar  2>/dev/null &
    pkill -u "$USER" -USR1 kitty   2>/dev/null &
    pkill -u "$USER" -USR1 cava    2>/dev/null &
    pkill -u "$USER" -USR2 btop    2>/dev/null &
    [[ -x "$HOME/.config/hypr/Scripts/restart-swayosd.sh" ]] \
        && bash "$HOME/.config/hypr/Scripts/restart-swayosd.sh" >/dev/null 2>&1 &
    python3 "$HOME/.config/quickshell/scripts/themectl.py" \
        reload --force --replace-symlinks >/dev/null 2>&1 &
    wait || true

    # Hyprland last, once every color file is in place
    have hyprctl && hyprctl reload >/dev/null 2>&1 || true
}

run_matugen() {
    local img=$1 seed=${2:-} role=${3:-accent} done_seed=0

    # 1. write ALL color files first (no hooks, nothing reloads yet)
    #    A colour picked in the picker wins over the image's own colour.
    if [[ "$seed" =~ ^#[0-9a-fA-F]{6}$ ]]; then
        local stype=$MATUGEN_SCHEME useed=$seed smode=$MODE_ACCENT
        case "$role" in
            dark)  smode=$MODE_DARK ;;
            light) smode=$MODE_LIGHT ;;
            *)     smode=$MODE_ACCENT ;;
        esac
        read -r useed stype < <(python3 - "$seed" "$role" "$MATUGEN_SCHEME" "$SEED_GREY_BELOW" \
            "$SEED_DARK_SAT" "$SEED_LIGHT_SAT" 2>/dev/null <<'PY' || echo "$seed $MATUGEN_SCHEME"
import colorsys, sys
h, role, default = sys.argv[1:4]
grey, dsat, lsat = (float(x) for x in sys.argv[4:7])
r, g, b = (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
hue, s, v = colorsys.rgb_to_hsv(r, g, b)
if s < grey:
    print(h, "scheme-neutral")                      # pure grey: nothing to tint with
elif role in ("dark", "light"):
    if role == "dark":
        s2, v2, scheme = max(s, dsat), 0.55, default            # deep and rich
    else:
        s2, v2, scheme = max(s, lsat), 0.75, "scheme-tonal-spot"  # soft pastel
    r, g, b = colorsys.hsv_to_rgb(hue, s2, v2)
    print("#%02x%02x%02x" % tuple(round(x * 255) for x in (r, g, b)), scheme)
else:
    print(h, default)
PY
        )
        echo "$(date +%T) role=$role seed=$seed -> using $useed scheme=$stype mode=$smode" >> "$CACHE_DIR/seed.log"
        if matugen color hex "$useed" -m "$smode" -t "$stype" 2>>"$CACHE_DIR/seed.log"; then
            done_seed=1
            # what the theme actually became (to see why a pick looks wrong)
            python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));c=d.get("colors",d);print("   result: accent="+str(c.get("onWallAccent"))+" bg="+str(c.get("bg"))+" fg="+str(c.get("fg")))' \
                "$HOME/.config/quickshell/theme.wallpaper.json" >> "$CACHE_DIR/seed.log" 2>&1 || true
        else
            warn "matugen could not use $seed (see $CACHE_DIR/seed.log); using the wallpaper's own colour"
        fi
    fi
    if (( ! done_seed )); then
        if ! matugen image -m "$MATUGEN_MODE" -t "$MATUGEN_SCHEME" \
            --source-color-index 0 "$img"; then
            warn "matugen failed; the wallpaper was still applied"
            return 0
        fi
    fi

    # 2. reload everything together
    reload_all

    # 3. spicetify is slow, so keep it detached
    if [[ -x "$SPICETIFY_SCRIPT" ]]; then
        nohup "$SPICETIFY_SCRIPT" >/dev/null 2>&1 &
        disown || true
    else
        warn "spicetify refresh skipped: $SPICETIFY_SCRIPT missing or not executable"
    fi
}

# ───────────── Main ─────────────
pick_backend

wallpaper=$(choose_wallpaper "${1:-}")
ext=${wallpaper##*.}; ext=${ext,,}

case "$ext" in
    gif|mp4|webm)
        have ffmpeg || die "ffmpeg is required to theme animated wallpapers"
        theme_image="$CACHE_DIR/matugen-frame.png"
        ffmpeg -y -loglevel error -i "$wallpaper" -frames:v 1 "$theme_image" \
            || die "could not extract a frame from $wallpaper"
        set_dynamic "$wallpaper"
        ;;
    *)
        theme_image=$wallpaper
        set_static "$wallpaper"
        ;;
esac

printf '%s\n' "$wallpaper" > "$CURRENT_FILE"

if [[ -n "$WALL_LINK" ]]; then
    mkdir -p "$(dirname "$WALL_LINK")"
    ln -sfn "$theme_image" "$WALL_LINK"
fi

run_matugen "$theme_image" "${2:-}" "${3:-}"

# lock screen + login screen follow the wallpaper and theme
"$HOME/.local/bin/wallpaper-sync" "$theme_image" >/dev/null 2>&1 || true
