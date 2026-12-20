-- Gen 3 wallpapers, skins, pointers and shadows
return function(mod, lib)
-- Gen 3 has no registry or hook for its storage screen, so the mod patches
-- PcChrome and BoxStorageUI, and falls through for anything that is not ours.
--
-- Wallpaper ids are saved in box.wallpaper as plain numbers and are positions
-- in GEN3_WALLPAPERS: append, never reorder. The cart's own are 1-17.
local FIRST_ID = 101

-- Wallpaper ids per theme: 1-16 are the cart's, 101 on are GEN3_WALLPAPERS.
local THEMES = {
  { name = "NATURE", ids = { 102, 106, 109, 111, 104, 116 } },
  { name = "FOOD", ids = { 101, 117, 118, 115, 108 } },
  { name = "ADVENTURE", ids = { 107, 112, 110, 103 } },
  { name = "RETRO", ids = { 105, 113, 114 } },
}
local WALLPAPERS = {
  { file = "pizza",        name = "PIZZA" },
  { file = "cascata",      name = "WATERFALL" },
  { file = "steampunk",    name = "STEAMPUNK" },
  { file = "sakura_notte", name = "SAKURA NIGHT" },
  { file = "vaporwave",    name = "VAPORWAVE" },
  { file = "laghetto",     name = "MOON POND" },
  { file = "space",        name = "SPACE" },
  { file = "candy",        name = "CANDY" },
  { file = "autumn",       name = "AUTUMN" },
  { file = "halloween",    name = "HALLOWEEN" },
  { file = "aurora",       name = "AURORA" },
  { file = "temple",       name = "TEMPLE" },
  { file = "arcade",       name = "ARCADE" },
  { file = "library",      name = "LIBRARY" },
  { file = "sushi",        name = "SUSHI" },
  { file = "clouds",       name = "SKY KINGDOM" },
  { file = "focaccia",     name = "FOCACCIA" },
  { file = "pesto",        name = "PESTO" },
}

-- A hue turn, a saturation and value scale, then a duotone mix (dark pixels
-- toward `lo`, light toward `hi`), applied to the cart's textures at draw time.
local SKINS = {
  { id = "original", name = "ORIGINAL" },
  { id = "minimal", name = "MINIMAL", panel = "panel_minimal", bg = "bg_minimal",
    tint = { hue = 0, sat = 0.25, val = 1.05, duo = 0.75,
             lo = { 0.18, 0.22, 0.25 }, hi = { 0.96, 0.97, 0.98 } },
    text = { fg = { 0.20, 0.24, 0.27 }, shadow = { 0.80, 0.83, 0.86 } },
    card = { bg = { 0.95, 0.96, 0.97 }, line = { 0.62, 0.68, 0.72 } } },
  { id = "minimal_dark", name = "MINIMAL DARK", panel = "panel_minimal_dark", bg = "bg_minimal_dark",
    tint = { hue = 0, sat = 0.25, val = 1, duo = 0.8,
             lo = { 0.06, 0.07, 0.08 }, hi = { 0.62, 0.68, 0.72 } },
    text = { fg = { 0.90, 0.93, 0.95 }, shadow = { 0.20, 0.22, 0.25 } },
    card = { bg = { 0.14, 0.15, 0.17 }, line = { 0.36, 0.72, 0.72 } } },
  { id = "night", name = "NIGHT", panel = "panel_night", bg = "bg_night",
    tint = { hue = 0, sat = 0.7, val = 0.9, duo = 0.65,
             lo = { 0.04, 0.06, 0.18 }, hi = { 0.60, 0.70, 0.95 } },
    text = { fg = { 0.90, 0.92, 1.00 }, shadow = { 0.16, 0.18, 0.38 } },
    card = { bg = { 0.13, 0.16, 0.32 }, line = { 0.55, 0.62, 0.90 } } },
  { id = "yolo", name = "YOLO FLUO", panel = "panel_yolo", bg = "bg_yolo",
    tint = { hue = 2.6, sat = 1.9, val = 1.15, duo = 0 },
    text = { fg = { 0.08, 0.02, 0.12 }, shadow = { 1.00, 1.00, 1.00 } },
    card = { bg = { 0.75, 1.00, 0.08 }, line = { 0.05, 0.02, 0.10 } } },
  { id = "gameboy", name = "GAME BOY", panel = "panel_gameboy", cardInset = 4, bg = "bg_gameboy",
    tint = { hue = 0, sat = 0, val = 1, duo = 1,
             lo = { 0.06, 0.22, 0.06 }, hi = { 0.61, 0.74, 0.06 } },
    text = { fg = { 0.06, 0.22, 0.06 }, shadow = { 0.55, 0.67, 0.06 } },
    card = { bg = { 0.55, 0.67, 0.06 }, line = { 0.19, 0.38, 0.19 } } },
  { id = "magma", name = "TEAM MAGMA", panel = "panel_magma", cardInset = 6, bg = "bg_magma",
    tint = { hue = 0, sat = 0.7, val = 1, duo = 0.7,
             lo = { 0.12, 0.05, 0.05 }, hi = { 1.0, 0.55, 0.25 } },
    text = { fg = { 0.20, 0.10, 0.08 }, shadow = { 0.85, 0.80, 0.75 } },
    card = { bg = { 0.93, 0.92, 0.88 }, line = { 0.85, 0.25, 0.10 } } },
  { id = "aqua", name = "TEAM AQUA", panel = "panel_aqua", cardInset = 6, bg = "bg_aqua",
    tint = { hue = 0, sat = 0.7, val = 1, duo = 0.7,
             lo = { 0.03, 0.08, 0.2 }, hi = { 0.6, 0.9, 1.0 } },
    text = { fg = { 0.08, 0.18, 0.35 }, shadow = { 0.75, 0.85, 0.95 } },
    card = { bg = { 0.85, 0.92, 0.97 }, line = { 0.10, 0.30, 0.55 } } },
  { id = "forest", name = "FOREST", panel = "panel_forest", cardInset = 7, bg = "bg_forest",
    tint = { hue = 0, sat = 0.7, val = 1, duo = 0.6,
             lo = { 0.18, 0.12, 0.06 }, hi = { 0.85, 0.95, 0.6 } },
    text = { fg = { 0.2, 0.14, 0.08 }, shadow = { 0.85, 0.8, 0.65 } },
    card = { bg = { 0.9, 0.84, 0.68 }, line = { 0.4, 0.28, 0.15 } } },
  { id = "ocean", name = "OCEAN", panel = "panel_ocean", cardInset = 7, bg = "bg_ocean",
    tint = { hue = 0, sat = 0.7, val = 1, duo = 0.6,
             lo = { 0.1, 0.3, 0.4 }, hi = { 0.9, 0.98, 1.0 } },
    text = { fg = { 0.12, 0.25, 0.32 }, shadow = { 0.85, 0.92, 0.95 } },
    card = { bg = { 0.95, 0.92, 0.82 }, line = { 0.35, 0.7, 0.75 } } },
  { id = "sakura", name = "SAKURA", panel = "panel_sakura", cardInset = 6, bg = "bg_sakura",
    tint = { hue = 0, sat = 0.7, val = 1, duo = 0.6,
             lo = { 0.35, 0.15, 0.2 }, hi = { 1.0, 0.9, 0.94 } },
    text = { fg = { 0.35, 0.15, 0.22 }, shadow = { 0.95, 0.85, 0.9 } },
    card = { bg = { 1.0, 0.96, 0.94 }, line = { 0.9, 0.55, 0.7 } } },
  { id = "cyber", name = "CYBER", panel = "panel_cyber", cardInset = 6, bg = "bg_cyber",
    tint = { hue = 0, sat = 0.7, val = 1, duo = 0.75,
             lo = { 0.02, 0.03, 0.06 }, hi = { 0.3, 0.95, 1.0 } },
    text = { fg = { 0.10, 0.10, 0.16 }, shadow = { 0.70, 0.72, 0.78 } },
    card = { bg = { 0.80, 0.82, 0.85 }, line = { 0.95, 0.20, 0.75 } } },
}

-- "hand" is the cart's own; the rest are 32x128 sheets in its four-frame
-- layout (idle, moving, grab, holding).
local POINTERS = { { id = "hand", name = "HAND" } }
-- The number is the file: 03 is gone, and the rest keep theirs so a saved
-- choice still finds its pointer.
for i, name in ipairs({ "ARROW", "GLOVE", false, "STAR", "PAW", "LEAF", "FLAME",
    "CRYSTAL", "MAGIC WAND", "QUILL", "SWORD", "PIZZA", "FISH", "HEART", "ROBOT",
    "GHOST", "BOLT", "CANDY CANE", "ANCHOR", "RAINBOW" }) do
  if name then
    POINTERS[#POINTERS + 1] = { id = string.format("pointer_%02d", i), name = name }
  end
end

-- the oval under the pointer on an empty slot: the cart draws it opaque
local SHADOWS = {
  { id = "soft", name = "SOFT", alpha = 0.5 },
  { id = "original", name = "ORIGINAL", alpha = 1 },
  { id = "off", name = "OFF", alpha = 0 },
}

  return {
    SKINS = SKINS,
    POINTERS = POINTERS,
    SHADOWS = SHADOWS,
    FIRST_ID = FIRST_ID,
    WALLPAPERS = WALLPAPERS,
    THEMES = THEMES,
  }
end
