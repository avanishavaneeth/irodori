------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
-- Cursor environment variables
hl.env("XCURSOR_THEME", "macOS")
hl.env("XCURSOR_SIZE", "26")
hl.env("HYPRCURSOR_THEME", "macOS")
hl.env("HYPRCURSOR_SIZE", "26")


-- Your existing config
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")

hl.config({
  decoration = {
    blur = {
      enabled = true,
      size = 3,
      passes = 3,
    },
  },
})

hl.layer_rule({
  match = { namespace = "waybar" },
  blur = true,
  ignore_alpha = 0.3,
  xray = false,
})
