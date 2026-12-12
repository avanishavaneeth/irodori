-- █▀▀▀▓ ▀▀▀▀▀ ▀▀▀▀▀▀ █▀  ▓ ▀▀▀▀▀ ▀▀▀▀▄
-- ██  ▒ ██▀▀▀   ██   ██  ▒ ██▀▀▀ ██  ▒
-- ▓█  ░ ▓█  ▓   ▓█   ▓█▄▄░ ▓█  ▓ ▓█▄▄▀
-- ▒█▄▄░ ▒█  ▒   ▒█   ▒█  ░ ▒█  ▒ ▒█  ▒
-- ░█  █ ░█  ░   ░█   ░█  █ ░█  ░ ░█  ░
-- ██  █ ██▄▄█   ██   ██  █ ██▄▄█ ██  █
-- ▀▀  ▀ ▀▀▀▀▀   ▀▀   ▀▀  ▀ ▀▀▀▀▀ ▀▀  ▀
require("config.color")
require("config.monitors")
require("config.autostart")
require("config.environment")
require("config.look")
require("config.misc")
require("config.input")
require("config.workspaces")
require("config.keybindings")

-- gtk-live-css: open GTK apps re-apply ~/.config/gtk-{3,4}.0/gtk.css as soon
-- as it changes. See https://github.com/benredrew/gtk-live-css.
hl.env("GIO_EXTRA_MODULES", os.getenv("HOME") .. "/.local/lib/gtk-live-css")
