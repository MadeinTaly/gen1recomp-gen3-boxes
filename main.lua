-- Gen 3 Box: a Ruby/Sapphire-style storage screen for Gen 1, Gold and Gen 3.

local COLS, ROWS = 5, 4
local PARTY_COLS, PARTY_ROWS = 3, 2

-- A 56-pixel cell is seven tiles, so it can carry a palette zone; a 28-pixel
-- one is three and a half and cannot. BIG asks for its surface via uiSize().
local LAYOUT = {
  classic = { cell = 28, gridX = 10, gridY = 16, partyX = 38, partyY = 40,
              scale = 0.5, w = 160, h = 144 },
  -- 16, not 20: the grid origin has to fall on a whole tile.
  big     = { cell = 56, gridX = 16, gridY = 32, partyX = 72, partyY = 72,
              scale = 1, w = 320, h = 288 },
}

-- Runs a file of lib/ once and returns what it made. require() does not reach a
-- mod's own files. A missing or broken one is an error: the mod must not load
-- half a screen.
local function loader(mod)
  local loaded = {}
  local function lib(name)
    if loaded[name] == nil then
      local path = "lib/" .. name .. ".lua"
      local source = mod:read(path)
      if not source then
        error(("%s is missing from %s: reinstall the mod"):format(path, mod.path), 0)
      end
      local chunk, err = load(source, "@" .. mod.path .. "/" .. path)
      if not chunk then error(("%s did not compile: %s"):format(path, err), 0) end
      loaded[name] = chunk()(mod, lib) or true
    end
    return loaded[name]
  end
  return lib
end

local function isGen3Boot(mod)
  if mod.generation ~= nil then return mod.generation == 3 end
  local ok, generation = pcall(function()
    return require("src.core.GameVersion").generation()
  end)
  return ok and generation == 3
end

-- Gen 3 has no registry or hook for its storage screen, so these patch
-- PcChrome and BoxStorageUI and fall through for anything that is not ours.
-- Each one wraps what the one before it left, so the order matters.
local GEN3_PARTS = { "options", "chrome", "menu", "view", "view_draw", "touch", "news", "pc" }

return function(mod)
  local lib = loader(mod)
  if isGen3Boot(mod) then
    for _, part in ipairs(GEN3_PARTS) do lib("gen3/" .. part) end
    return
  end

  local Boxes = require("src.pokemon.Boxes")
  local Party = require("src.pokemon.Party")
  local Font = require("src.render.Font")
  -- The cursor is a glyph code, not a character: ">" is not in the charmap.
  local okTheme, Theme = pcall(require, "src.ui.Theme")
  if not okTheme then Theme = nil end
  local Assets = require("src.render.Assets")
  -- Sprites.path raises `pokemon.sprite` with the live mon, which is how a
  -- shiny tells itself apart from another of the same species (issue #2).
  local Sprites = require("src.pokemon.Sprites")
  local Screens = require("src.ui.Screens")
  local Strings = require("src.core.Strings")
  local Stats = require("src.pokemon.Stats")
  local Sound = require("src.core.Sound")

  local SCREEN = "Gen3Box"

  -- ------- which generation is running
  --
  -- Asked fresh on every call: a save carries `generation` once it exists; the
  -- fallback is pcall'd because the test harness runs without a booted game.
  local function isGen2(game)
    local save = game and game.save
    if save and save.generation ~= nil then
      return save.generation == 2
    end
    local ok, generation = pcall(function()
      return require("src.core.GameVersion").generation()
    end)
    return ok and generation == 2
  end

  -- modkit's MK409 flags this pair as a hardcoded Gen 1 screen id: a false
  -- positive, isGen2(game) picks between them.
  local SCREEN_SUMMARY_GEN1 = "SummaryMenu"
  local SCREEN_SUMMARY_GEN2 = "Gen2SummaryMenu"

  -- `gen1Only` rows are left out of the menu on a Gold boot.
  local schema = {
    { key = "access", label = "OPEN FROM", type = "choice", default = "both",
      choices = {
        { "START+PC", "both" },
        { "START", "start" },
        { "PC", "pc" },
      } },
    { key = "wrap", label = "CURSOR WRAP", type = "toggle", default = true },
    -- Off by default: free healing is an economy change.
    { key = "heal", label = "BOX HEALS", type = "toggle", default = false },
    { key = "grid", label = "GRID", type = "choice", default = "classic",
      gen1Only = true,
      choices = {
        { "CLASSIC", "classic" },
        { "BIG", "big" },
      } },
    -- As many 5x4 panels as fit, each with its own name and wallpaper. GRID
    -- still picks the size of a cell.
    { key = "fullscreen", label = "FULL SCREEN", type = "toggle",
      default = true },
    -- Off leaves the buttons-only screen exactly. Two fingers drive GRID.
    { key = "touch", label = "TOUCH", type = "toggle", default = true },
    -- ONE animates only the Pokemon under the cursor.
    { key = "anim", label = "ANIMATE", type = "choice", default = "all",
      choices = {
        { "ALL", "all" },
        { "ONE", "one" },
        { "OFF", "off" },
      } },
    -- The neighbouring boxes, sliced by the screen edge.
    { key = "peek", label = "PEEK NEXT BOX", type = "toggle", default = true },
    { key = "placeCry", label = "PLACE CRY", type = "toggle", default = true },
    -- Does nothing unless Wilds of Kanto is installed.
    { key = "owSprites", label = "OW SPRITES", type = "toggle", default = true },
    -- Off pins every wallpaper at phase zero.
    { key = "animate", label = "ANIMATE", type = "toggle", default = true },
    -- How opaque each slot is over the wallpaper.
    { key = "slots", label = "SLOTS", type = "choice", default = "15",
      choices = {
        { "CLEAR", "0" },
        { "10%", "10" },
        { "15%", "15" },
        { "25%", "25" },
        { "40%", "40" },
        { "60%", "60" },
        { "80%", "80" },
      } },
    -- How opaque the header and footer bands are. Zero is honoured if a save
    -- carries it, but not offered.
    { key = "bands", label = "BANDS", type = "choice", default = "SOLID",
      choices = {
        { "SOLID", "SOLID" },
        { "60%", "60" },
        { "30%", "30" },
        { "15%", "15" },
      } },
  }

  -- Published twice: at load only the ROM version can be asked, and game.ready
  -- settles it with a game in hand. define() never touches stored values.
  local function publishOptions(game)
    local rows = {}
    for _, row in ipairs(schema) do
      if not (row.gen1Only and isGen2(game)) then rows[#rows + 1] = row end
    end
    mod.options:define(rows)
  end

  publishOptions(nil)
  mod.events:on("game.ready", function(payload)
    publishOptions(payload and payload.game)
  end)

  -- ------- FULL SCREEN: a surface shaped like the device
  --
  -- The engine takes any surface between 160x144 and 640x576 through uiSize()
  -- and falls back to 160x144 outside it (Renderer:setUISize).
  local MIN_W, MIN_H, MAX_W, MAX_H = 160, 144, 640, 576

  -- 56 is the size of a battle picture, so it is drawn whole.
  local FULL_CELL = 56
  -- The save first, the option second: `mod.options` has no setter, so a pinch
  -- lands in `mod.save` and the option is what a fresh save starts from.
  local function gridChoice()
    local okS, saved = pcall(function() return mod.save:get("grid") end)
    if okS and (saved == "big" or saved == "classic") then return saved end
    local ok, value = pcall(function() return mod.options:get("grid") end)
    return (ok and value) or "classic"
  end

  local function setGridChoice(value)
    if value ~= "big" and value ~= "classic" then return false end
    if gridChoice() == value then return false end
    local ok = pcall(function() mod.save:set("grid", value) end)
    return ok and gridChoice() == value
  end

  local function fullCell()
    return gridChoice() == "classic" and 28 or FULL_CELL
  end

  local function panelSize(cell)
    return 5 * cell + 8, 4 * cell + 24
  end
  local PANEL_W, PANEL_H = panelSize(FULL_CELL)

  local function fullOn()
    local ok, value = pcall(function() return mod.options:get("fullscreen") end)
    return ok and value == true
  end

  local function windowSize()
    local ok, w, h = pcall(function()
      return love.graphics.getDimensions()
    end)
    if ok and type(w) == "number" and w > 0 and h > 0 then return w, h end
    return MIN_W, MIN_H
  end

  local function fullLayout()
    local ww, wh = windowSize()
    -- The window's own proportions, as large as the engine's caps allow. The
    -- scale is fractional; wantsFillScale tells the renderer to blit at it.
    local cell = fullCell()
    local panelW, panelH = panelSize(cell)
    local k = math.max(ww / MAX_W, wh / MAX_H, 1)
    local w = math.max(MIN_W, math.min(MAX_W, math.floor(ww / k)))
    local h = math.max(MIN_H, math.min(MAX_H, math.floor(wh / k)))
    -- One whole panel has to fit across, even on a narrow phone.
    w = math.max(w, math.min(MAX_W, panelW + 8))
    w, h = w - w % 8, h - h % 8
    -- whole tiles: palette zones are addressed in tiles
    local acrossN = math.max(1, math.floor((w - 8) / panelW))
    local downN = math.max(1, math.floor((h - 20) / panelH))
    return {
      cell = cell, scale = 1, w = w, h = h,
      full = true, acrossN = acrossN, downN = downN,
      panelW = panelW, panelH = panelH,
      -- Both origins are multiples of 8: zones are addressed in tiles, and the
      -- palette pass emits none at all when an origin is off the tile grid.
      gridX = math.floor(((w - acrossN * panelW) / 2 + 6) / 8) * 8,
      gridY = 24,
      partyX = math.floor((w - PARTY_COLS * cell) / 2)
        - (math.floor((w - PARTY_COLS * cell) / 2) % 8),
      partyY = math.floor((h - PARTY_ROWS * cell) / 2)
        - (math.floor((h - PARTY_ROWS * cell) / 2) % 8),
    }
  end

  local function layout(game)
    -- Gen 1 asks for the full surface through uiSize(), Gold draws itself over
    -- the window through drawWidescreen. BIG is Gen 1 only: Game2 never asks a
    -- state for its uiSize.
    if fullOn() then return fullLayout() end
    if isGen2(game) then return LAYOUT.classic end
    return LAYOUT[gridChoice()] or LAYOUT.classic
  end

  -- BOX HEALS runs once, when the screen closes, through the engine's own
  -- Pokemon Centre routine. The party is left alone: it is not storage.
  local Pokemon = require("src.pokemon.Pokemon")

  local function healing()
    local ok, value = pcall(function() return mod.options:get("heal") end)
    return ok and value and true or false
  end

  local function placeCryOn()
    local ok, value = pcall(function() return mod.options:get("placeCry") end)
    if not ok then return true end
    if value == nil then return true end
    return value and true or false
  end

  -- The slot opacity, 0..1. An unreadable value falls to the default rather
  -- than to invisible.
  local function slotAlpha()
    local ok, value = pcall(function() return mod.options:get("slots") end)
    if not ok then return 0.15 end
    local n = tonumber(value)
    if not n then return 0.15 end
    return math.max(0, math.min(100, n)) / 100
  end

  -- The opacity of the header and footer bands, 0..1, or nil for SOLID. Nil is
  -- not 1: solid bands need no caption ink.
  local function bandAlpha()
    local ok, value = pcall(function() return mod.options:get("bands") end)
    if not ok or value == nil or value == "SOLID" then return nil end
    local n = tonumber(value)
    if not n then return nil end
    return math.max(0, math.min(100, n)) / 100
  end

  -- Black captions, or white when the scene's palette is dark.
  local function captionInk(paper)
    local palette = paper and paper.palette
    if not palette then return nil end
    local total, n = 0, 0
    for i = 1, 4 do
      local c = palette[i]
      if type(c) == "table" and c[1] and c[2] and c[3] then
        total = total + 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]
        n = n + 1
      end
    end
    if n == 0 then return nil end
    if total / n < 110 then return { 255, 255, 255 } end
    return { 0, 0, 0 }
  end

  local function bandTint(paper)
    local palette = paper and paper.palette
    if not palette then return nil end
    local best, bestLuma
    for i = 1, 4 do
      local c = palette[i]
      if type(c) == "table" and c[1] and c[2] and c[3] then
        local luma = 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]
        if not bestLuma or luma > bestLuma then best, bestLuma = c, luma end
      end
    end
    if best and bestLuma >= 170 then return best end
    return nil
  end

  local function peekOn()
    local ok, value = pcall(function() return mod.options:get("peek") end)
    return ok and value == true
  end

  local function animateOn()
    local ok, value = pcall(function() return mod.options:get("animate") end)
    if not ok then return true end
    return value ~= false
  end

  local function owSpritesOn()
    local ok, value = pcall(function() return mod.options:get("owSprites") end)
    if not ok then return false end
    return value and true or false
  end

  -- Read per call, so a change in the manager takes effect on the next menu.
  local function access() return mod.options:get("access") or "both" end
  local function onStart() local a = access() return a == "both" or a == "start" end
  local function onPC() local a = access() return a == "both" or a == "pc" end

  -- save.boxes and save.party ARE the storage: plain compact arrays this
  -- screen rearranges in place, the shape the vanilla PC and the save expect.

  local function boxList(game) return game.save.boxes[game.save.currentBox] end

  local function defOf(game, mon) return game.data.pokemon[mon.species] end

  -- The species record can be missing: a save outlives the mod that added the
  -- species.
  local function nameOf(game, mon)
    -- An egg must never be called by its species (issue #8).
    if mon.isEgg then return mon.nickname or Strings("EGG") end
    local def = defOf(game, mon)
    return mon.nickname or (def and def.name) or mon.species or "?"
  end

  -- Names live in mod.save under boxNames. A save that went through a
  -- converter may hand the keys back as strings, so both are tried.
  local function boxName(n)
    local names = mod.save:get("boxNames")
    local custom = names and (names[n] or names[tostring(n)])
    if type(custom) == "string" and custom ~= "" then return custom end
    return Strings("BOX %d", n)
  end

  -- The wallpapers: one entry per scene, with a pattern (lib/scenes.lua) and a
  -- four-colour palette. The colours are authored here, none come from a ROM.
  -- PLAIN has no palette at all, so an untouched box draws no scene.
  local WALLPAPERS = {
    { id = "PLAIN",  pattern = "PLAIN",  palette = nil },
    { id = "SEA",    pattern = "SEA",
      palette = { { 232, 246, 252 }, { 150, 205, 232 }, { 70, 140, 190 }, { 20, 60, 100 } } },
    { id = "FOREST", pattern = "FOREST",
      palette = { { 236, 248, 232 }, { 168, 214, 150 }, { 88, 150, 84 }, { 30, 70, 40 } } },
    { id = "SKY",    pattern = "SKY",
      palette = { { 240, 250, 255 }, { 186, 224, 248 }, { 120, 178, 226 }, { 50, 96, 150 } } },
    { id = "CAVE",   pattern = "CAVE",
      palette = { { 198, 247, 255 }, { 103, 165, 189 }, { 40, 76, 108 }, { 12, 22, 43 } } },
    { id = "CITY",   pattern = "CITY",
      palette = { { 254, 226, 166 }, { 152, 163, 207 }, { 73, 82, 131 }, { 24, 31, 59 } } },
    { id = "SNOW",   pattern = "SNOW",
      palette = { { 250, 252, 255 }, { 216, 230, 244 }, { 158, 184, 212 }, { 70, 96, 130 } } },
    { id = "NIGHT",  pattern = "NIGHT",
      palette = { { 30, 30, 40 }, { 70, 70, 92 }, { 140, 140, 168 }, { 226, 226, 240 } } },
    -- Memphis prints use the first colour as their backdrop and the next two
    -- as contrasting inks; the painter adds ivory, yellow and black accents.
    { id = "90S",    pattern = "90S",
      palette = { { 152, 115, 195 }, { 246, 142, 185 }, { 71, 209, 194 }, { 47, 31, 80 } } },
    -- Two of these run their ramp backwards, as NIGHT does: dark scenes.
    { id = "DESERT", pattern = "DESERT",
      palette = { { 252, 238, 208 }, { 240, 196, 130 }, { 202, 142, 86 }, { 116, 72, 52 } } },
    { id = "VOLCANO", pattern = "VOLCANO",
      palette = { { 38, 26, 32 }, { 92, 44, 52 }, { 208, 96, 44 }, { 252, 206, 128 } } },
    { id = "SPACE",  pattern = "SPACE",
      palette = { { 14, 12, 30 }, { 54, 46, 96 }, { 128, 118, 196 }, { 238, 238, 255 } } },
    { id = "CASTLE", pattern = "CASTLE",
      palette = { { 255, 225, 165 }, { 150, 144, 166 }, { 71, 79, 105 }, { 22, 27, 48 } } },
    { id = "SAKURA", pattern = "SAKURA",
      palette = { { 255, 244, 248 }, { 250, 202, 220 }, { 214, 126, 164 }, { 92, 60, 84 } } },
    { id = "STORM",  pattern = "STORM",
      palette = { { 226, 230, 238 }, { 150, 160, 180 }, { 84, 94, 118 }, { 34, 38, 52 } } },
    { id = "CIRCUIT", pattern = "CIRCUIT",
      palette = { { 16, 26, 24 }, { 30, 64, 58 }, { 92, 200, 150 }, { 206, 255, 226 } } },
    { id = "TRAIN",  pattern = "TRAIN",
      palette = { { 240, 236, 226 }, { 196, 188, 172 }, { 128, 122, 112 }, { 52, 50, 48 } } },
    -- FAVOURITE has no look of its own: it wears one of the wallpapers marked
    -- with SELECT. It stays last in the list.
    { id = "FAVE", pattern = "PLAIN", palette = nil },
  }
  local WALLPAPER_BY_ID = {}
  for _, w in ipairs(WALLPAPERS) do WALLPAPER_BY_ID[w.id] = w end

  -- ------- who drew it
  --
  -- Every scene starts with the one drawn in code and then lists the artists
  -- whose work ships with the mod. The name is the credit shown in the menu;
  -- licences are in THIRD_PARTY_NOTICES.md.
  local ART = "mods/gen3_box/assets/wallpapers/"
  -- Pixels per tick for the slow pan of a still layer.
  local STILL_DRIFT = 0.03
  -- A style is a list of layers, back to front: L(file, speed, still). Only a
  -- layer whose right edge continues into its left may have a speed;
  -- `tools/check_wallpaper.py` measures that, and the file names carry the
  -- verdict (_far and _near loop, _base and _still do not). Speed zero pans
  -- slowly across the spare width and turns back; `still = true` stops that too.
  --
  -- V(name, palette, pattern) is a drawn variant: the same scene in another
  -- palette, or another scene's pattern.
  local function V(name, palette, pattern)
    return { by = name, palette = palette, pattern = pattern }
  end

  local function L(image, speed, still)
    return { image = ART .. image, speed = speed or 0, still = still or nil }
  end

  local WALLPAPER_ART = {
    SEA    = { { by = "GEN3 BOX" },
               { by = "SCRIBE",    layers = { L("sea_scribe_near.png", 0.05) } },
               { by = "REACTOR",   layers = { L("sea_reactorcore_base.png", 0.06) } },
               V("GEN3 DEEP", { { 18, 40, 72 }, { 30, 74, 122 }, { 66, 140, 190 }, { 150, 220, 236 } }),
               V("GEN3 DAWN", { { 254, 238, 226 }, { 244, 186, 168 }, { 176, 132, 156 }, { 60, 52, 92 } }) },
    FOREST = { { by = "GEN3 BOX" },
               { by = "ANSIMUZ",   layers = { L("forest_ansimuz_still.png") } },
               { by = "MATIASVME", layers = { L("forest_matiasvme_base.png", 0.02),
                                              L("forest_matiasvme_near.png", 0.09) } },
               V("GEN3 AUTUMN", { { 252, 238, 214 }, { 232, 176, 100 }, { 186, 106, 56 }, { 74, 46, 34 } }),
               V("GEN3 NIGHT", { { 22, 32, 34 }, { 40, 62, 58 }, { 92, 130, 104 }, { 196, 226, 198 } }) },
    SKY    = { { by = "GEN3 BOX" },
               { by = "DUSTDFG",   layers = { L("sky_dustdfg_base.png"),
                                              L("sky_dustdfg_far.png", 0.05),
                                              L("sky_dustdfg_near.png", 0.11) } },
               { by = "FABINHOSC", layers = { L("sky_fabinhosc_still.png") } },
               { by = "GRUMPY",    layers = { L("sky_grumpydiamond_base.png", 0.02),
                                              L("sky_grumpydiamond_far.png", 0.06) } },
               V("GEN3 AURORA", { { 12, 18, 34 }, { 40, 72, 96 }, { 96, 214, 176 }, { 214, 246, 226 } }, "AURORA"),
               V("GEN3 DUSK", { { 254, 226, 196 }, { 244, 158, 128 }, { 156, 100, 140 }, { 44, 40, 78 } }) },
    CAVE   = { { by = "GEN3 BOX" },
               { by = "ADMURIN",   layers = { L("cave_admurin_near.png", 0.04) } },
               { by = "PWL",       layers = { L("cave_pwl_base.png", 0.02) } },
               { by = "JONATHAN",  layers = { L("cave_jonathan_base.png", 0.02) } },
               V("GEN3 ICE", { { 232, 244, 252 }, { 176, 208, 232 }, { 104, 146, 190 }, { 40, 56, 88 } }),
               V("GEN3 EMBER", { { 30, 22, 24 }, { 74, 44, 40 }, { 168, 92, 56 }, { 244, 196, 132 } }) },
    CITY   = { { by = "GEN3 BOX" },
               { by = "FABINHOSC", layers = { L("city_fabinhosc_still.png"),
                                              L("city_fabinhosc_base.png"),
                                              L("city_fabinhosc_near.png", 0.12) } },
               { by = "ANSIMUZ",   layers = { L("city_ansimuz_base.png", 0.02) } },
               { by = "ANSIMUZ 2", layers = { L("city_ansimuz2_base.png") } },
               V("GEN3 NEON", { { 16, 12, 32 }, { 62, 30, 88 }, { 214, 62, 150 }, { 92, 240, 236 } }),
               V("GEN3 DAWN", { { 252, 234, 222 }, { 232, 178, 168 }, { 152, 122, 148 }, { 52, 46, 70 } }) },
    SNOW   = { { by = "GEN3 BOX" },
               { by = "ADMURIN",   layers = { L("snow_admurin_base.png"),
                                              L("snow_admurin_still.png") } },
               { by = "EMCEE",     layers = { L("snow_emcee_base.png", 0.02) } },
               { by = "JETREL",    layers = { L("snow_jetrel_base.png", 0.02) } },
               { by = "TIOAIMAR",  layers = { L("snow_tioaimar_base.png", 0.02) } },
               { by = "RUBBERDUCK", layers = { L("snow_rubberduck_base.png", 0.02) } },
               V("GEN3 DUSK", { { 250, 226, 232 }, { 208, 178, 210 }, { 140, 128, 176 }, { 52, 50, 84 } }) },
    NIGHT  = { { by = "GEN3 BOX" },
               { by = "LEYREN",    layers = { L("night_leyren_base.png") } },
               { by = "LLGD",      layers = { L("night_llgd_base.png", 0.05) } },
               { by = "FRIDARUIZ", layers = { L("night_fridaruiz_base.png", 0.02) } },
               { by = "TIGITAL",   layers = { L("night_tigital_base.png", 0.03) } },
               V("GEN3 BLOOD", { { 26, 14, 20 }, { 72, 26, 36 }, { 160, 58, 62 }, { 244, 196, 168 } }),
               V("GEN3 MOSS", { { 14, 24, 22 }, { 34, 58, 50 }, { 84, 132, 104 }, { 206, 232, 200 } }) },
    ["90S"] = { { by = "GEN3 BOX" },
               V("GEN3 MINT", { { 117, 205, 183 }, { 250, 121, 143 }, { 128, 91, 194 }, { 28, 70, 70 } }),
               V("GEN3 SUNSET", { { 247, 164, 112 }, { 224, 81, 139 }, { 92, 131, 211 }, { 75, 40, 66 } }),
               V("GEN3 GRAPE", { { 69, 43, 108 }, { 250, 135, 192 }, { 94, 220, 202 }, { 27, 17, 46 } }),
               V("GEN3 MONO", { { 212, 212, 212 }, { 144, 144, 144 }, { 92, 92, 92 }, { 30, 30, 30 } }),
               V("GEN3 BLUE", { { 92, 155, 218 }, { 255, 151, 178 }, { 91, 225, 198 }, { 27, 48, 88 } }),
               V("GEN3 PINK", { { 235, 145, 180 }, { 129, 90, 194 }, { 66, 203, 187 }, { 73, 35, 72 } }),
               V("GEN3 PRISM", { { 59, 39, 99 }, { 240, 116, 175 }, { 64, 206, 203 }, { 24, 17, 43 } }, "90S_PRISM"),
               V("GEN3 PRISM MINT", { { 56, 131, 119 }, { 250, 134, 152 }, { 158, 223, 174 }, { 20, 49, 51 } }, "90S_PRISM"),
               V("GEN3 PRISM BLUE", { { 43, 83, 155 }, { 248, 126, 171 }, { 89, 201, 228 }, { 18, 32, 65 } }, "90S_PRISM"),
               V("GEN3 PRISM SUN", { { 182, 83, 68 }, { 252, 166, 100 }, { 102, 191, 205 }, { 61, 28, 41 } }, "90S_PRISM"),
               V("GEN3 PRISM ROSE", { { 166, 73, 117 }, { 249, 169, 189 }, { 88, 209, 187 }, { 58, 25, 60 } }, "90S_PRISM") },
    SAKURA = { { by = "GEN3 BOX" },
               V("GEN3 NIGHT", { { 26, 22, 44 }, { 62, 48, 86 }, { 176, 108, 154 }, { 250, 216, 232 } }),
               V("GEN3 DUSK", { { 252, 226, 214 }, { 244, 168, 156 }, { 186, 106, 132 }, { 70, 44, 68 } }),
               V("GEN3 SNOW", { { 252, 252, 254 }, { 218, 232, 244 }, { 152, 176, 206 }, { 66, 78, 104 } }),
               V("GEN3 EMBER", { { 254, 240, 216 }, { 246, 186, 108 }, { 208, 106, 62 }, { 78, 46, 40 } }) },
    STORM  = { { by = "GEN3 BOX" },
               V("GEN3 NIGHT", { { 22, 26, 40 }, { 52, 60, 84 }, { 108, 122, 156 }, { 208, 220, 240 } }),
               V("GEN3 DUSK", { { 242, 226, 226 }, { 190, 168, 178 }, { 122, 106, 128 }, { 46, 40, 56 } }),
               V("GEN3 SEA", { { 224, 240, 240 }, { 148, 190, 194 }, { 76, 122, 136 }, { 26, 46, 60 } }),
               V("GEN3 MONO", { { 240, 240, 240 }, { 170, 170, 170 }, { 100, 100, 100 }, { 30, 30, 30 } }) },
    CIRCUIT = { { by = "GEN3 BOX" },
               V("GEN3 AMBER", { { 26, 20, 12 }, { 62, 46, 22 }, { 210, 152, 48 }, { 254, 232, 176 } }),
               V("GEN3 BLUE", { { 12, 18, 34 }, { 28, 48, 88 }, { 82, 148, 232 }, { 206, 232, 255 } }),
               V("GEN3 RED", { { 26, 12, 16 }, { 64, 22, 30 }, { 208, 60, 66 }, { 252, 200, 196 } }),
               V("GEN3 MONO", { { 16, 16, 16 }, { 48, 48, 48 }, { 140, 140, 140 }, { 236, 236, 236 } }) },
    TRAIN  = { { by = "GEN3 BOX" },
               V("GEN3 NIGHT", { { 20, 22, 32 }, { 46, 50, 68 }, { 104, 108, 132 }, { 226, 228, 240 } }),
               V("GEN3 DUSK", { { 252, 226, 194 }, { 226, 162, 122 }, { 142, 100, 96 }, { 46, 38, 44 } }),
               V("GEN3 SNOW", { { 250, 252, 254 }, { 206, 220, 232 }, { 136, 156, 176 }, { 52, 60, 72 } }),
               V("GEN3 SEPIA", { { 246, 234, 206 }, { 204, 178, 140 }, { 138, 112, 82 }, { 56, 44, 34 } }) },
    DESERT = { { by = "GEN3 BOX" },
               { by = "EMCEE",     layers = { L("desert_emcee_base.png", 0.02),
                                              L("desert_emcee_near.png", 0.07) } },
               { by = "CETHIEL",   layers = { L("desert_cethiel_base.png", 0.02) } },
               { by = "BEVOULIIN", layers = { L("desert_bevouliin_base.png", 0.03) } },
               V("GEN3 DUSK", { { 254, 224, 196 }, { 240, 158, 122 }, { 168, 96, 116 }, { 52, 40, 66 } }),
               V("GEN3 MOON", { { 24, 26, 44 }, { 56, 58, 88 }, { 132, 128, 152 }, { 236, 232, 220 } }) },
    VOLCANO = { { by = "GEN3 BOX" },
               { by = "TIOAIMAR",  layers = { L("volcano_tioaimar_base.png", 0.02),
                                              L("volcano_tioaimar_near.png", 0.06) } },
               V("GEN3 ASH", { { 26, 24, 26 }, { 62, 58, 62 }, { 138, 128, 126 }, { 232, 224, 214 } }),
               V("GEN3 NIGHT", { { 14, 14, 26 }, { 44, 34, 62 }, { 168, 68, 92 }, { 250, 190, 120 } }),
               V("GEN3 EMBER", { { 30, 18, 14 }, { 84, 34, 22 }, { 220, 104, 32 }, { 254, 226, 150 } }) },
    SPACE  = { { by = "GEN3 BOX" },
               { by = "CLICKETY",  layers = { L("space_theclicketyboom_base.png", 0.03) } },
               { by = "RAWDANITSU", layers = { L("space_rawdanitsu_base.png") } },
               { by = "BONSAI",    layers = { L("space_bonsai_base.png", 0.04) } },
               { by = "SCREAMING", layers = { L("space_screaming_base.png", 0.02) } },
               V("GEN3 RED", { { 22, 10, 18 }, { 72, 24, 48 }, { 190, 74, 96 }, { 252, 222, 214 } }) },
    CASTLE = { { by = "GEN3 BOX" },
               { by = "JETREL",    layers = { L("castle_jetrel_base.png") } },
               { by = "RUBBERDUCK", layers = { L("castle_rubberduck_base.png") } },
               { by = "ANSIMUZ",   layers = { L("castle_ansimuz_base.png") } },
               V("GEN3 DUSK", { { 250, 226, 214 }, { 202, 170, 172 }, { 128, 106, 118 }, { 44, 38, 48 } }),
               V("GEN3 NIGHT", { { 22, 24, 36 }, { 50, 54, 74 }, { 112, 118, 146 }, { 226, 230, 244 } }) },
    PLAIN  = { { by = "GEN3 BOX" } },
    FAVE   = { { by = "GEN3 BOX" } },
  }
  mod.exports.wallpaperArt = WALLPAPER_ART

  -- ------- favourites
  --
  -- A set under `favePapers`. `favePaper`, a single pair, is the shape an early
  -- beta saved; it is folded in once.
  local function faveList()
    local list = mod.save:get("favePapers")
    if type(list) ~= "table" then
      list = {}
      local old = mod.save:get("favePaper")
      if type(old) == "table" and type(old.id) == "string" then
        list[1] = { id = old.id, art = tonumber(old.art) or 1 }
      end
      mod.save:set("favePapers", list)
    end
    return list
  end

  local function faveIndexOf(id, art)
    for i, f in ipairs(faveList()) do
      if f.id == id and (tonumber(f.art) or 1) == art then return i end
    end
    return nil
  end

  -- true if it is now a favourite, false if removed
  local function toggleFave(id, art)
    local list = faveList()
    local at = faveIndexOf(id, art)
    if at then
      table.remove(list, at)
      mod.save:set("favePapers", list)
      return false
    end
    list[#list + 1] = { id = id, art = art }
    mod.save:set("favePapers", list)
    return true
  end

  -- Drawn per box and held for the session, so a box wearing FAVOURITE does
  -- not reshuffle every frame.
  local faveRoll = {}
  local function favePick(n)
    local list = faveList()
    if #list == 0 then return nil end
    local key = tostring(n or 0)
    local at = faveRoll[key]
    if not at or at > #list then
      at = math.random(#list)
      faveRoll[key] = at
    end
    local f = list[at]
    return f.id, tonumber(f.art) or 1
  end

  -- FAVE is a pointer, so every reader resolves it here
  local function resolvePaper(id, art, n)
    if id == "FAVE" then
      local fid, fart = favePick(n)
      if fid then return fid, fart end
      return "PLAIN", 1
    end
    return id, art
  end

  local function artFor(paperId)
    return WALLPAPER_ART[paperId] or { { by = "GEN3 BOX" } }
  end
  mod.exports.wallpaperArt = WALLPAPER_ART
  mod.exports.wallpapers = WALLPAPERS

  -- ------- what a box remembers
  --
  -- Up to 1.9.x a bare id string per box, meaning the first artist; now
  -- { id, art }. Both shapes are read.
  local function paperEntry(n)
    local papers = mod.save:get("boxPapers")
    local e = papers and (papers[n] or papers[tostring(n)])
    if type(e) == "string" then return { id = e, art = 1 } end
    if type(e) == "table" and type(e.id) == "string" then
      return { id = e.id, art = tonumber(e.art) or 1 }
    end
    return { id = "PLAIN", art = 1 }
  end

  local function setPaperEntry(n, id, art)
    local papers = mod.save:get("boxPapers")
    if not papers then
      papers = {}
      mod.save:set("boxPapers", papers)
    end
    papers[n] = { id = id, art = art }
    papers[tostring(n)] = nil
  end

  local function paperIdOf(n)
    local e = paperEntry(n)
    local id = resolvePaper(e.id, e.art, n)
    return WALLPAPER_BY_ID[id] and id or "PLAIN"
  end

  local function paperOf(n, entry)
    local id = entry and resolvePaper(entry.id, entry.art, n) or paperIdOf(n)
    return WALLPAPER_BY_ID[id] or WALLPAPER_BY_ID.PLAIN
  end

  -- the artist of the wallpaper this box is wearing
  local function artOf(n, entry)
    local e = entry or paperEntry(n)
    local id, art = resolvePaper(e.id, e.art, n)
    local list = artFor(id)
    return list[math.max(1, math.min(#list, art))] or list[1]
  end

  -- A Gold egg is a whole Pokemon with `isEgg = true`: its species, level and
  -- palette are the hatchling's and must never be shown (issue #8). The picture
  -- is the one the engine's own box draws, or ICON_EGG's first frame for a
  -- cache extracted before EggPic existed.
  local function eggArt(game)
    local data = game and game.data or {}
    local gfx = data.gen2MenuGfx and data.gen2MenuGfx.eggHatch
    if gfx and type(gfx.egg) == "string" then
      local ok, img = pcall(Assets.image, gfx.egg)
      if ok and img then return img, nil end
    end
    local icons = data.gen2Icons and data.gen2Icons.icons
    local entry = icons and icons.ICON_EGG
    if not (entry and type(entry.image) == "string") then return nil end
    local ok, img = pcall(Assets.image, entry.image)
    if not (ok and img) then return nil end
    local w = entry.width or 16
    local h = math.min(entry.height or 16, img:getHeight())
    if (entry.frames or 1) > 1 then h = math.floor(h / entry.frames) end
    local okQ, quad = pcall(love.graphics.newQuad, 0, 0, w, h,
      img:getWidth(), img:getHeight())
    if not okQ then return nil end
    return img, quad
  end

  local function picOf(game, mon)
    -- Before any sprite pack: one keyed by species would show the hatchling.
    -- No path goes back, so nothing tries to animate an egg.
    if mon and mon.isEgg then
      local img, quad = eggArt(game)
      return img, false, nil, quad
    end
    local def = defOf(game, mon)
    if not def then return nil end

    -- The per-instance answer first, the species record second. A pack can
    -- answer with a path that is not a plain image, and Assets.image can return
    -- nil without throwing, so the image itself is tested.
    local seen = {}
    local function tryPath(path)
      if type(path) ~= "string" or path == "" or seen[path] then return nil end
      seen[path] = true
      local ok, img = pcall(Assets.image, path)
      if ok and img then return img end
      return nil
    end

    -- `trueColor` is the sprite pack's word that its art is already coloured
    -- (issue #4).
    local okPath, resolved, trueColor = pcall(Sprites.path, game.data,
      mon.species, "front", { mon = mon, kind = "summary" })

    -- Unown: the letter is a property of the mon, and the species record's
    -- spriteFront is letter A (issue #7).
    local formPath = nil
    do
      local okU, Unown = pcall(require, "src.core.gen2.Unown")
      if okU and type(Unown) == "table" and mon.species == Unown.SPECIES then
        local letter = Unown.monLetter(mon)
        if letter then
          formPath = Unown.formSprite(game.data and game.data.pokemon, letter)
          -- With no `letters` table formSprite falls back to letter A's picture
          -- (src/core/gen2/Unown.lua). Comparing paths would reject a real A, so
          -- the table itself is asked.
          local letters = def and def.letters
          local named = letters and Unown.name(Unown.index(letter))
          if not (named and letters[named]) then formPath = nil end
        end
      end
    end

    -- For Unown the form beats the pack: `pokemon.sprite` is keyed by species,
    -- so a pack would put one picture on all twenty-six forms. A pack that draws
    -- the forms provides them through the species' `letters`.
    if okPath and not formPath then
      local img = tryPath(resolved)
      if img then return img, trueColor and true or false, resolved end
    end
    if formPath then
      local img = tryPath(formPath)
      if img then return img, def.trueColor and true or false, formPath end
      -- the form's file is missing: the pack's answer is better than nothing
      local hooked = okPath and tryPath(resolved) or nil
      if hooked then return hooked, trueColor and true or false, resolved end
    end

    -- The species record: an engine with no seam, a wrapper that threw, or art
    -- this screen cannot draw.
    return tryPath(def.spriteFront), def.trueColor and true or false, def.spriteFront
  end

  -- ------- packs that number their frames
  --
  -- `pokemon.sprite` always answers frame one; the frames beside it are the
  -- same name with the next number (.../25/001.png). The run must start at 1,
  -- or `025.png` would walk into the next species. Cached by path, so a shiny
  -- gets its own set.
  local animFrameFor
  do
    local ANIM_MAX = 64    -- a bad match stops here rather than never
    local ANIM_EVERY = 6   -- logic steps per sprite frame, about 10fps
    local cache = {}
    function animFrameFor(path, firstImg, tick)
      if type(path) ~= "string" or not firstImg then return firstImg end
      local frames = cache[path]
      if frames == nil then
        local dir, num, ext = path:match("^(.*[/\\])(%d+)(%.[%a%d]+)$")
        if not dir or tonumber(num) ~= 1 then
          cache[path] = false
          return firstImg
        end
        local pattern = "%s%0" .. #num .. "d%s"
        frames = { firstImg }
        for i = 2, ANIM_MAX do
          local ok, img = pcall(Assets.image, pattern:format(dir, i, ext))
          if not (ok and img) then break end
          frames[#frames + 1] = img
        end
        if #frames < 2 then frames = false end
        cache[path] = frames
      end
      if not frames then return firstImg end
      return frames[1 + math.floor((tick or 0) / ANIM_EVERY) % #frames]
    end
  end

  -- ------- marks
  --
  -- mon.gen3Marks is a four-character "0"/"1" string: one value survives the
  -- save serializer whole.
  local MARK_ORDER = { "CIRCLE", "SQUARE", "TRIANGLE", "HEART" }
  local MARK_LETTER = { CIRCLE = 1, SQUARE = 2, TRIANGLE = 3, HEART = 4 }

  local function getMark(mon, name)
    local s = mon.gen3Marks
    if type(s) ~= "string" then return false end
    local i = MARK_LETTER[name]
    return s:sub(i, i) == "1"
  end

  local function setMark(mon, name, on)
    local s = mon.gen3Marks
    if type(s) ~= "string" or #s ~= 4 then s = "0000" end
    local i = MARK_LETTER[name]
    mon.gen3Marks = s:sub(1, i - 1) .. (on and "1" or "0") .. s:sub(i + 1)
  end

  local function anyMarks(mon)
    local s = mon.gen3Marks
    return type(s) == "string" and s:find("1", 1, true) ~= nil
  end

  -- ------- MAIL (Gen 2 only)
  --
  -- Gold keeps letters in save.mail.party keyed by party slot, not by mon
  -- (src/core/gen2/Mail.lua), so moving mons with table.insert/remove has to
  -- move the letters too.
  local function gen2Mail()
    local ok, Mail = pcall(require, "src.core.gen2.Mail")
    return ok and type(Mail) == "table" and Mail or nil
  end

  local function monHoldsMail(mon)
    local Mail = gen2Mail()
    return Mail ~= nil and Mail.monHoldsMail(mon) == true
  end

  -- The mirror of Mail.removeSlot for an arrival: shifts the letters from
  -- `slot` up one and clears it, so the newcomer never inherits one.
  local function gen2InsertPartySlot(game, slot)
    local Mail = gen2Mail()
    if not Mail then return end
    local party = Mail.state(game.save).party
    for i = Mail.PARTY_LENGTH, slot + 1, -1 do
      party[i] = party[i - 1]
    end
    party[slot] = nil
  end

  -- Fills only a missing stat block, like Stats.ensure does on Gen 1, with the
  -- Gen 2 formula (split Special).
  local function gen2EnsureStats(game, mon)
    if type(mon) ~= "table" or mon.stats ~= nil then return end
    local def = defOf(game, mon)
    if type(def) ~= "table" or type(def.baseStats) ~= "table" then return end
    local ok, Gen2Mon = pcall(require, "src.battle.gen2.Mon")
    if not ok or not Gen2Mon then return end
    local okStats, stats = pcall(Gen2Mon.stats, def.baseStats, mon.dvs,
      mon.level or 1, mon.statExp)
    if not okStats or type(stats) ~= "table" then return end
    mon.stats = stats
    mon.hp = math.max(0, math.min(tonumber(mon.hp) or stats.hp, stats.hp))
  end

  -- Pokemon.heal restores PP from src.core.Data, the Gen 1 singleton, and
  -- needs mon.stats; on Gold neither holds. HealParty's recipe on game.data.
  local function gen2Heal(game, mon)
    -- HealParty skips eggs: they have no stat block yet.
    if type(mon) ~= "table" or mon.isEgg then return end
    gen2EnsureStats(game, mon)
    if type(mon.stats) ~= "table" then return end
    mon.hp = mon.stats.hp
    mon.status = nil
    local moves = game.data and game.data.moves
    if type(moves) ~= "table" or type(mon.moves) ~= "table" then return end
    for _, mv in ipairs(mon.moves) do
      local mdef = moves[mv.id]
      if mdef then
        mv.pp = mdef.pp + (mv.ppUps or 0) * math.floor(mdef.pp / 5)
      end
    end
  end

  -- The wallpaper painter, shared with other mods through mod.exports.

  local function shade(paper, n, alpha)
    local c = paper.palette and paper.palette[n]
    if not c then return end
    love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, alpha or 1)
  end

  -- Rows of rectangles, so the edge steps instead of feathering.
  local function poly(...)
    local f = love.graphics.polygon
    if f then f(...) end
  end

  local function disc(cx, cy, r)
    for dy = -r, r do
      local half = math.floor(math.sqrt(math.max(0, r * r - dy * dy)))
      if half > 0 then
        love.graphics.rectangle("fill", cx - half, cy + dy, half * 2, 1)
      end
    end
  end

  local artImages = {}
  local function artImage(style)
    if not (style and style.image) then return nil end
    local hit = artImages[style.image]
    if hit ~= nil then return hit or nil end
    local ok, img = pcall(Assets.image, style.image)
    artImages[style.image] = (ok and img) or false
    return (ok and img) or nil
  end

  local function drawArt(style, w, h, t)
    local layers = style and style.layers
    if not layers and style and style.image then
      layers = { { image = style.image, speed = style.speed or 0 } }
    end
    if not layers then return false end
    local drew = false
    for _, layer in ipairs(layers) do
      local img = artImage(layer)
      if img then
        local okDim, iw, ih = pcall(function()
          return img:getWidth(), img:getHeight()
        end)
        if okDim and iw and iw > 0 and ih and ih > 0 then
          -- The smallest whole scale that covers, capped at two: past that the
          -- pixels are too big, so what is left uncovered is repeated instead.
          local scale = math.max(1, math.min(2,
            math.max(math.ceil(h / ih), math.floor(w / 160))))
          local span = iw * scale
          local rows = ih * scale

          -- Only what loops slides. A still strip is centred and panned over the
          -- width it has spare.
          local ox = 0
          local range = span - w
          if (layer.speed or 0) > 0 then
            ox = math.floor(t * layer.speed) % span
          elseif range > 0 and not layer.still then
            local sweep = t * STILL_DRIFT + range / 2
            local u = sweep % (2 * range)
            ox = math.floor(u <= range and u or (2 * range - u))
          elseif range > 0 then
            ox = math.floor(range / 2)
          end

          -- ------- and down: crop from the middle, or repeat
          local oy = rows >= h and math.floor((rows - h) / 2) or 0
          local ok = pcall(function()
            love.graphics.setColor(1, 1, 1, 1)
            local y = -oy
            repeat
              local x = -ox
              while x < w do
                love.graphics.draw(img, x, y, 0, scale, scale)
                x = x + span
              end
              y = y + rows
            until y >= h
          end)
          drew = drew or ok
        end
      end
    end
    love.graphics.setColor(0, 0, 0, 1)
    return drew
  end

  -- Tree silhouettes are reusable masks, never cached colours or animation frames.
  local treeMasks, treeMaskW, treeMaskH = {}, 0, 0

  -- Original scenes share a pixel grid and a 32-second loop at 60 ticks/s.
  -- Geometry stays still; only weather, water and explicitly travelling layers move.
  local function drawPattern(paper, w, h, t)
    local pattern = paper.pattern
    local phase = (t % 1920) / 1920
    local tau = math.pi * 2
    local c = paper.palette
    local darkFirst = c[1][1] + c[1][2] + c[1][3] < c[4][1] + c[4][2] + c[4][3]
    local ink, shadow, leaf, light = darkFirst and 1 or 4, darkFirst and 2 or 3,
      darkFirst and 3 or 2, darkFirst and 4 or 1
    local function wave(turns, offset)
      return math.sin(tau * (phase * (turns or 1) + (offset or 0)))
    end
    local function rect(tone, alpha, x, y, rw, rh)
      if rw <= 0 or rh <= 0 then return end
      shade(paper, tone, alpha)
      love.graphics.rectangle("fill", math.floor(x), math.floor(y),
        math.max(1, math.floor(rw)), math.max(1, math.floor(rh)))
    end
    local function ball(tone, alpha, x, y, radius)
      shade(paper, tone, alpha)
      disc(math.floor(x), math.floor(y), math.max(1, math.floor(radius)))
    end
    local function stroke(tone, alpha, x1, y1, x2, y2, width)
      shade(paper, tone, alpha)
      x1, y1, x2, y2 = math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2)
      if x1 == x2 or y1 == y2 then
        love.graphics.rectangle("fill", math.min(x1, x2), math.min(y1, y2),
          math.abs(x2 - x1) + (width or 1), math.abs(y2 - y1) + (width or 1))
        return
      end
      local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
      for n = 0, steps do
        love.graphics.rectangle("fill", math.floor(x1 + (x2 - x1) * n / steps),
          math.floor(y1 + (y2 - y1) * n / steps), width or 1, width or 1)
      end
    end
    local function hash(i, salt)
      return math.floor(((i * 2654435761 + (salt or 0) * 2246822519) % 4294967296) / 65536)
    end
    local function cloud(x, y, size, tone, alpha)
      -- Paint the silhouette once: overlapping translucent discs leave dark seams.
      for dy = -4 * size, 2 * size do
        local left, right = math.huge, -math.huge
        for lobe = 0, 2 do
          local cx, cy = (2 + lobe * 3) * size, lobe == 1 and -size or 0
          local radius = (lobe == 1 and 3 or 2) * size
          if math.abs(dy - cy) <= radius then
            local half = math.floor(math.sqrt(radius * radius - (dy - cy)^2))
            left, right = math.min(left, cx - half), math.max(right, cx + half)
          end
        end
        if dy >= 0 then left, right = 0, size * 10 end
        if right > left then rect(tone, alpha, x + left, y + dy, right - left, 1) end
      end
    end
    local function haze(tone, bottom, topAlpha, bottomAlpha)
      for y = 0, math.ceil(bottom) - 1, 2 do
        rect(tone, topAlpha + (bottomAlpha - topAlpha) * y / math.max(1, bottom),
          0, y, w, math.min(2, math.ceil(bottom) - y))
      end
    end
    local function pine(x, base, size, tone, alpha)
      rect(tone, alpha, x - 1, base - size, 2, size)
      for tier = 0, 2 do
        local top = base - size * 5 + tier * size
        for dy = 0, size * 2 do
          local half = math.floor(dy * 0.55 + tier * size * 0.2)
          rect(tone, alpha, x - half, top + dy, half * 2 + 1, 1)
        end
      end
    end
    local function broadleaf(x, base, size, mirror, blossom, alpha)
      if x + size * 72 < 0 or x - size * 72 > w or base < 0 or base - size * 118 > h then return end
      if treeMaskW ~= w or treeMaskH ~= h then
        treeMasks, treeMaskW, treeMaskH = {}, w, h
      end
      local stretchX, stretchY, skew = 1, 1, 0
      local function shape(tone, opacity, points, ox, oy, scale)
        local p, minY, maxY = {}, math.huge, -math.huge
        for i = 1, #points, 2 do
          local u, v = points[i] * stretchX + points[i + 1] * skew, points[i + 1] * stretchY
          p[i] = math.floor(x + ((ox or 0) + u * (scale or 1)) * size * mirror)
          p[i + 1] = math.floor(base + ((oy or 0) + v * (scale or 1)) * size)
          minY, maxY = math.min(minY, p[i + 1]), math.max(maxY, p[i + 1])
        end
        local originX, originY = p[1], p[2]
        for i = 1, #p, 2 do p[i], p[i + 1] = p[i] - originX, p[i + 1] - originY end
        local key = table.concat(p, ",")
        local mask = treeMasks[key]
        if not mask then
          mask = {}
          -- LOVE fills convex polygons only; cache the concave shape's scanlines.
          for yy = minY - originY, maxY - originY do
            local intersections = {}
            for i = 1, #p, 2 do
              local j = i + 2 > #p and 1 or i + 2
              local x1, y1, x2, y2 = p[i], p[i + 1], p[j], p[j + 1]
              if (y1 <= yy and y2 > yy) or (y2 <= yy and y1 > yy) then
                intersections[#intersections + 1] = x1 + (yy - y1) / (y2 - y1) * (x2 - x1)
              end
            end
            table.sort(intersections)
            for i = 1, #intersections - 1, 2 do
              local left, right = math.floor(intersections[i]), math.ceil(intersections[i + 1])
              local previous = mask[#mask]
              if previous and previous[1] == left and previous[3] == right - left + 1
                and previous[2] + previous[4] == yy then
                previous[4] = previous[4] + 1
              else
                mask[#mask + 1] = { left, yy, right - left + 1, 1 }
              end
            end
          end
          treeMasks[key] = mask
        end
        shade(paper, tone, opacity * alpha)
        for _, band in ipairs(mask) do
          local left, top = math.max(0, originX + band[1]), math.max(0, originY + band[2])
          local right = math.min(math.ceil(w), originX + band[1] + band[3])
          local bottom = math.min(math.ceil(h), originY + band[2] + band[4])
          if right > left and bottom > top then
            love.graphics.rectangle("fill", left, top, right - left, bottom - top)
          end
        end
      end
      local function limb(ax, ay, bx, by, startWidth, endWidth)
        local dx, dy = bx - ax, by - ay
        local length = math.sqrt(dx * dx + dy * dy)
        local nx, ny = -dy / length, dx / length
        shape(ink, 1, {ax + nx * startWidth, ay + ny * startWidth,
          bx + nx * endWidth, by + ny * endWidth,
          bx - nx * endWidth, by - ny * endWidth,
          ax - nx * startWidth, ay - ny * startWidth})
      end
      -- Tapered forks and flared roots remain visible through the crown's gaps.
      shape(ink, 1, {-13,0,-7,-7,-5,-22,-7,-37,-4,-52,0,-70,5,-74,
        3,-51,3,-31,8,-10,15,-1,7,-3,4,-7,3,0,-2,-2,-3,-8,-7,-2})
      limb(-3,-42,-15,-59,4,2)
      limb(-15,-59,-34,-66,2,0.6)
      limb(-15,-59,-18,-84,2,0.6)
      limb(0,-57,18,-73,4,1.7)
      limb(18,-73,36,-77,1.7,0.5)
      limb(18,-73,22,-96,1.7,0.5)
      limb(-2,-64,1,-90,2.5,0.6)
      limb(3,-31,17,-49,2,0.7)
      limb(17,-49,20,-59,0.7,0.2)
      limb(17,-49,27,-55,0.7,0.2)
      shape(shadow, 0.85, {-7,-4,-3,-18,-4,-34,-2,-49,1,-60,0,-40,0,-23,4,-8,8,-3,3,-5,0,-13,-1,-2})
      shape(leaf, 0.35, {-6,-9,-4,-24,-5,-34,-3,-43,-3,-29,-2,-18,-3,-10})
      if alpha > 0.5 then
        shape(shadow, 0.8, {-1,-28,1,-36,2,-27,1,-22})
        shape(ink, 0.9, {-1,-29,0,-33,1,-28,0,-25})
      end
      -- Original jagged foliage groups: broad lit planes, a broken lower edge,
      -- and a few connected leaf marks rather than circular lobes or random dots.
      local edge = {-14,0,-12,-4,-9,-4,-10,-8,-5,-8,-4,-12,0,-10,3,-14,
        7,-11,12,-12,11,-8,16,-6,13,-2,17,1,12,4,14,7,8,8,7,12,
        2,10,-1,13,-5,10,-10,11,-9,6,-14,5,-12,2}
      local lit = {-12,-2,-9,-5,-9,-8,-4,-7,-3,-10,1,-8,4,-12,7,-9,
        11,-10,10,-6,14,-5,10,-2,12,1,7,1,6,5,2,3,-1,6,-4,3,-9,4,-8,0}
      local top = {-8,-5,-5,-7,-1,-5,2,-8,6,-7,8,-9,10,-6,6,-3,
        2,-4,0,-1,-4,-3,-8,-2}
      local flatter = {-15,0,-13,-3,-14,-5,-9,-5,-9,-8,-4,-7,-2,-10,
        2,-9,6,-11,8,-8,13,-8,12,-5,16,-3,14,0,16,3,11,4,12,7,
        7,7,5,10,1,9,-3,11,-6,8,-10,9,-10,5,-14,4,-12,1}
      local marks = {{-5,-5,0.75},{4,-6,0.8},{-8,1,0.65},{1,1,0.85},{7,4,0.7},{-3,6,0.65}}
      local groups = {
        {-29,-73,1.12},{-10,-92,1.27},{14,-97,1.10},{35,-83,1.08},
        {17,-75,1.16},{-15,-73,1.20},{-35,-58,0.83},{-4,-58,0.94},{32,-63,0.94},
      }
      for i, group in ipairs(groups) do
        local gx, gy, scale = group[1], group[2], group[3]
        if blossom then gx, gy = gx * 1.18, gy * 0.76 - 12 end
        stretchX = 0.86 + (i * 3 % 5) * 0.09
        stretchY = 1.12 - (i * 2 % 5) * 0.07
        skew = (i % 3 - 1) * 0.16
        local outline = i % 2 == 0 and flatter or edge
        local sway = math.floor(wave(1, i * 0.035) * 1.3) / math.max(size, 0.1)
        gx = gx + sway
        local cx, cy = x + gx * size * mirror, base + gy * size
        local reach = scale * size * 25
        if cx + reach >= 0 and cx - reach <= w and cy + reach >= 0 and cy - reach <= h then
          shape(ink, 0.55, outline, gx, gy + 2, scale)
          shape(shadow, 1, outline, gx, gy, scale)
          shape(leaf, 0.9, lit, gx, gy, scale)
          if alpha > 0.5 then
            shape(light, blossom and 0.35 or 0.3, top, gx, gy - 1, scale)
            shape(leaf, 0.85, {-9,5,-5,4,-3,6,0,4,3,6,0,8,-4,7,-7,9}, gx, gy, scale)
            shape(shadow, 0.72, {4,-1,8,-2,11,0,8,2,7,5,5,3}, gx, gy, scale)
            for j, mark in ipairs(marks) do
              local mx = gx + (mark[1] + (i + j) % 3 - 1) * scale
              local my = gy + mark[2] * scale
              local ms = mark[3] * scale
              if blossom then
                shape(light, j < 4 and 0.82 or 0.58,
                  {-3,0,-1,-2,1,-1,3,-2,5,0,4,2,1,2,0,4,-2,2,-4,2}, mx, my, ms)
                shape(shadow, 0.5, {1,1,3,0,3,2,1,3}, mx, my, ms)
              else
                shape(j < 4 and light or leaf, j < 4 and 0.6 or 0.95,
                  {-5,0,-3,-2,1,-2,2,-3,5,-2,3,0,0,0,-1,2,-4,2}, mx, my, ms)
                shape(shadow, 0.75, {-4,2,-1,0,2,1,4,0,3,2,0,3,-2,3}, mx, my, ms)
              end
            end
          end
        end
      end
    end
    local function stars(count, bottom, tone)
      for i = 1, count do
        local x, y = hash(i, 4) % math.max(1, w), hash(i, 8) % math.max(1, bottom)
        local alpha = 0.28 + 0.4 * (wave(2 + i % 3, i * 0.137) + 1) / 2
        rect(tone, alpha, x, y, 1, 1)
        if i % 13 == 0 then
          rect(tone, alpha * 0.4, x - 1, y, 3, 1)
          rect(tone, alpha * 0.4, x, y - 1, 1, 3)
        end
      end
    end
    local function ripples(top, bottom, tone, alpha, count)
      for i = 0, count do
        local y = top + hash(i, 3) % math.max(1, bottom - top)
        local length = 3 + hash(i, 9) % 14
        local x = (hash(i, 2) + phase * (w + 40) * (1 + i % 2)) % (w + 40) - 20
        rect(tone, alpha * (0.55 + 0.45 * wave(2, i * 0.19)^2), x, y, length, 1)
      end
    end
    rect(1, 1, 0, 0, w, h)

    if pattern == "SEA" then
      -- A reef frames the open water; distant fish stay small and low contrast.
      haze(3, h, 0.09, 0.64)
      for i = 0, math.ceil(w / 54) do
        local x = i * 54 - 22 + wave(1, i * 0.12) * 5
        shade(paper, 1, 0.13)
        poly("fill", x, 0, x + 7, 0, x + 42, h, x + 19, h)
      end
      for x = 0, w, 4 do
        local y = 5 + math.floor(math.sin(x / 17 + phase * tau * 2) * 2)
        rect(1, 0.72, x, y, 4, 2)
        rect(2, 0.65, x, y + 4, 4, 2)
      end
      for rank = 0, 1 do
        for x = 0, w, 2 do
          local y = h - 18 + rank * 9 + math.sin(x / 21 + rank * 2) * 5
          rect(rank == 0 and 3 or 4, rank == 0 and 0.65 or 0.8, x, y, 2, h - y)
        end
      end
      for i = 0, math.ceil(w / 23) do
        local x, base = i * 23 + 5, h - 8 - i % 3
        for branch = -1, 1 do
          local tall = 15 + hash(i + branch, 2) % 16
          for dy = 0, tall, 3 do
            local bend = wave(3, i * 0.17 + dy / 100) * dy / 12
            rect(3, 0.85, x + branch * 3 + bend, base - dy, 2, 4)
            if dy % 9 == 0 then rect(2, 0.7, x + branch * 3 + bend - 2, base - dy, 3, 1) end
          end
        end
        if i % 2 == 0 then
          ball(2, 1, x + 10, base, 5)
          for arm = -2, 2 do
            stroke(2, 0.95, x + 10, base, x + 10 + arm * 3, base - 10 + math.abs(arm) * 2, 2)
          end
          rect(1, 0.8, x + 8, base - 3, 3, 1)
        end
      end
      for i = 0, 10 do
        local x = (phase * (w + 32) * (1 + i % 2) + i * 47) % (w + 32) - 16
        local y = h * (0.26 + (i % 4) * 0.12) + wave(3, i / 7) * 2
        local s = i % 4 == 0 and 2 or 1
        rect(3, 0.85, x, y, 5 * s, 2 * s)
        rect(3, 0.85, x + s, y - s, 3 * s, 4 * s)
        stroke(3, 0.85, x, y + s, x - 2 * s, y - s, s)
        stroke(3, 0.85, x, y + s, x - 2 * s, y + 3 * s, s)
        rect(1, 0.9, x + 4 * s, y, 1, 1)
      end
      local jx, jy = w * 0.77 + wave(1) * 4, h * 0.40 + wave(2) * 7
      for dy = -6, 0 do
        local half = math.floor(math.sqrt(36 - dy * dy))
        rect(1, 0.5, jx - half, jy + dy, half * 2, 1)
      end
      rect(1, 0.8, jx - 6, jy, 12, 1)
      for k = -2, 2 do
        for dy = 1, 10 do
          rect(2, 0.75, jx + k * 2 + wave(4, k / 7 + dy / 25), jy + dy, 1, 1)
        end
      end
      for i = 0, 11 do
        local y = h + 4 - (phase * (h + 12) * (2 + i % 2) + i * 29) % (h + 12)
        rect(1, 0.65, hash(i, 1) % w + wave(2, i / 5) * 2, y, 1, 2)
      end

    elseif pattern == "FOREST" then
      local floorY = math.floor(h * 0.66)
      rect(2, 0.25, 0, 0, w, h)
      ball(light, 0.75, w * 0.66, h * 0.25, 23)
      for i = 0, math.ceil(w / 38) do
        local x = i * 38 + hash(i, 1) % 9
        broadleaf(x, floorY + 3, h / 144 * (0.42 + i % 2 * 0.06),
          i % 2 == 0 and 1 or -1, false, 0.24)
      end
      for x = 0, w, 2 do
        local y = floorY + math.sin(x / 28) * 5
        rect(3, 0.42, x, y, 2, h - y)
      end
      -- The winding stream gives the clearing a quiet centre.
      for y = floorY, h do
        local depth = (y - floorY) / math.max(1, h - floorY)
        local cx = w * 0.55 + math.sin(depth * 4) * w * 0.12
        local width = 3 + depth * depth * w * 0.42
        rect(2, 0.95, cx - width / 2 - 2, y, width + 4, 1)
        rect(light, 0.75, cx - width / 2, y, width, 1)
        if y % 7 == 0 then rect(3, 0.35, cx - width / 3 + wave(2, y / 20) * 2, y, width / 2, 1) end
      end
      local treeSize = math.max(0.4, math.min(w / 160, h / 144))
      broadleaf(w * 0.09, h * 0.92, treeSize, 1, false, 1)
      broadleaf(w * 0.97, h * 0.98, treeSize * 1.13, -1, false, 1)
      for i = 0, math.ceil(w / 9) do
        local x = i * 9 + hash(i, 4) % 4
        local y = h - 6 - hash(i, 3) % 13
        if x < w * 0.32 or x > w * 0.74 then
          stroke(ink, 0.6, x, y + 4, x - 2, y, 1)
          stroke(ink, 0.6, x, y + 4, x + 3, y - 2, 1)
          if i % 3 == 0 then
            rect(leaf, 1, x + 1, y - 1, 4, 2)
            rect(light, 1, x + 2, y - 2, 2, 1)
          end
        end
      end
      for i = 0, 7 do
        local x, y = hash(i, 6) % w + wave(1, i / 5) * 3, h * 0.35 + hash(i, 8) % math.max(1, h * 0.45)
        ball(light, 0.08 + 0.08 * wave(3, i / 7), x, y, 3)
        rect(light, 0.5 + 0.4 * wave(3, i / 7), x, y, 1, 1)
      end

    elseif pattern == "SKY" then
      haze(3, h, 0.38, 0.02)
      ball(1, 0.25, w * 0.73, h * 0.23, 23)
      ball(1, 1, w * 0.73, h * 0.23, 13)
      for rank = 0, 2 do
        local span, size = w + 110, 3 + rank * 2
        for i = 0, math.ceil(w / 90) + 1 do
          local x = (i * span / (math.ceil(w / 90) + 2) + phase * span * (rank + 1)) % span - 80
          local y = h * (0.48 + rank * 0.2) + i % 2 * 8
          cloud(x, y + 3, size, 3, 0.22 + rank * 0.09)
          cloud(x - 2, y, size, 1, 0.95)
          rect(2, 0.55, x + size * 2, y + size, size * 6, 2)
          rect(2, 0.35, x + size * 4, y + size * 2 - 1, size * 5, 1)
        end
      end
      for i = 0, 4 do
        local x = (phase * (w + 20) + i * 19) % (w + 20) - 10
        local y = h * 0.36 + (i % 3) * 4
        local wing = wave(12, i / 5) > 0 and -2 or 1
        stroke(4, 0.6, x - 2, y + wing, x, y, 1)
        stroke(4, 0.6, x, y, x + 2, y + wing, 1)
      end

    elseif pattern == "CAVE" then
      rect(4, 0.88, 0, 0, w, h)
      local lake = math.floor(h * 0.74)
      -- Receding vaults frame the pale opening and its reflection.
      for rank = 0, 2 do
        local cx, top = w * 0.59, 16 + rank * 9
        local radius = math.max(8, w * (0.43 - rank * 0.10))
        for x = math.max(0, cx - radius), math.min(w, cx + radius), 2 do
          local dx = (x - cx) / radius
          local y = top + (1 - math.sqrt(math.max(0, 1 - dx * dx))) * h * 0.48
            + math.floor(math.sin(x / 7 + rank) * 2)
          rect(rank == 0 and 3 or 2, 0.38 + rank * 0.13, x, y, 2, lake - y + 8)
          rect(2, 0.28, x, y, 2, 2)
        end
      end
      for i = 0, 19 do
        local x = hash(i, 6) % w
        local y = 20 + hash(i, 8) % math.max(1, lake - 25)
        if x < w * 0.45 or x > w * 0.72 then
          rect(3, 0.18, x, y, 6 + i % 7, 1)
          rect(1, 0.07, x + 2, y - 1, 4 + i % 5, 1)
        end
      end
      local fallsX, fallsTop = math.floor(w * 0.60), math.floor(h * 0.28)
      rect(1, 0.13, fallsX - 6, fallsTop, 13, lake - fallsTop)
      rect(1, 0.3, fallsX - 2, fallsTop, 5, lake - fallsTop)
      for i = 0, 8 do
        local y = fallsTop + (phase * 8 + i / 9) % 1 * math.max(1, lake - fallsTop - 4)
        rect(1, 0.35, fallsX - 3 + i % 3 * 3, y, 1, 4)
      end
      rect(3, 0.9, 0, lake, w, h - lake)
      for i = 0, 3 do
        local age = (phase * 4 + i / 4) % 1
        rect(1, (1 - age) * 0.2, fallsX - age * 16, lake + age * 5, age * 32 + 2, 1)
      end
      for y = lake + 2, h, 3 do
        local width = (h - y) / math.max(1, h - lake) * w * 0.43
        rect(1, 0.25, w * 0.59 - width / 2 + wave(3, y / 19) * 3, y, width, 1)
      end
      for side = 0, 1 do
        local x = side == 0 and 0 or w - 18
        rect(4, 0.82, x, 0, 18, h)
        for i = 0, 8 do
          local y, width = i * h / 9, 14 + hash(i, side) % 12
          rect(3, 0.3, side == 0 and 0 or w - width, y, width, 3)
        end
      end
      for i = 0, math.ceil(w / 23) do
        local x, len = i * 23 + 3, 10 + hash(i, 2) % 20
        for dy = 0, len do rect(4, 0.9, x - (len - dy) / 5, dy, (len - dy) * 0.4 + 1, 1) end
      end
      for cluster = 0, 2 do
        local x = (cluster == 1 and w * 0.85 or w * (0.12 + cluster * 0.15))
        local base = h - 5 - cluster % 2 * 8
        ball(1, 0.04 + 0.03 * wave(2, cluster / 3), x, base - 9, 19)
        for k = -1, 1 do
          local tall, cx = 11 + (k + cluster * 2) % 3 * 6, x + k * 6
          shade(paper, 2, 0.95)
          poly("fill", cx - 3, base, cx - 3, base - tall + 5, cx, base - tall, cx + 3, base - tall + 5, cx + 3, base)
          stroke(1, 0.6 + wave(2, cluster / 3) * 0.2, cx, base - tall + 2, cx, base - 1, 1)
          stroke(3, 0.7, cx + 2, base - tall + 5, cx + 2, base, 1)
        end
      end
      for i = 0, 2 do
        local x, age = w * (0.3 + i * 0.19), (phase * 8 + i / 3) % 1
        if age < 0.8 then
          rect(1, 0.5, x, 24 + age / 0.8 * math.max(1, lake - 26), 1, 3)
        else
          local r = (age - 0.8) * 30
          rect(1, 0.5 * (1 - (age - 0.8) * 5), x - r, lake + 2, r * 2 + 1, 1)
        end
      end
      ripples(lake + 3, h, 1, 0.2, 12)

    elseif pattern == "CITY" then
      local bank = math.floor(h * 0.75)
      rect(4, 1, 0, 0, w, h)
      haze(3, bank, 0.12, 0.85)
      ball(1, 0.95, w * 0.77, h * 0.18, 10)
      ball(2, 0.6, w * 0.79, h * 0.16, 3)
      stars(math.floor(w / 7), bank * 0.55, 1)
      -- Each building owns a slot wider than its facade; no per-building wrapping.
      for rank = 0, 1 do
        local pitch = rank == 0 and 30 or 40
        local base = bank - (rank == 0 and 6 or 0)
        for i = -1, math.ceil(w / pitch) do
          local x = i * pitch + (rank == 0 and 13 or 2)
          local bw = pitch - 10 - hash(i, rank + 1) % 5
          local bh = (rank == 0 and 25 or 19) + hash(i, rank + 5) % (rank == 0 and 32 or 33)
          local tone = rank == 0 and 3 or 4
          rect(tone, rank == 0 and 0.5 or 0.86, x, base - bh, bw, bh)
          rect(2, rank == 0 and 0.35 or 0.65, x + 1, base - bh + 1, 2, bh - 1)
          rect(tone, 0.75, x + 4, base - bh - 3, bw - 8, 3)
          if i % 3 == 0 then stroke(tone, 0.8, x + bw / 2, base - bh - 10, x + bw / 2, base - bh - 3, 1) end
          for row = 0, math.floor((bh - 9) / 8) do
            for col = 0, math.floor((bw - 7) / 6) do
              local on = hash(i * 17 + row * 3 + col, rank + 3) % 5 > 0
              local alpha = on and (0.45 + 0.18 * wave(1, i * 0.13 + row / 7)) or 0.12
              rect(1, alpha, x + 4 + col * 6, base - bh + 6 + row * 8, 2, 3)
            end
          end
        end
      end
      rect(4, 1, 0, bank, w, 7)
      rect(2, 0.8, 0, bank, w, 1)
      for i = 0, math.ceil(w / 49) do
        local x = 14 + i * 49
        rect(4, 1, x, bank - 12, 1, 12)
        rect(4, 1, x - 2, bank - 12, 5, 1)
        ball(1, 0.12, x, bank - 10, 5)
        rect(1, 0.95, x - 1, bank - 11, 3, 2)
      end
      rect(3, 0.75, 0, bank + 7, w, h - bank - 7)
      for i = 0, math.ceil(w / 20) do
        for row = 0, 5 do
          local length = 3 + hash(i + row, 3) % 10
          rect(1, 0.32 - row * 0.035, i * 20 + wave(3, row / 8) * 3, bank + 10 + row * 4, length, 1)
        end
      end
      ripples(bank + 8, h, 2, 0.45, 14)

    elseif pattern == "SNOW" then
      local horizon = math.floor(h * 0.59)
      rect(2, 0.65, 0, 0, w, h)
      ball(1, 0.8, w * 0.72, h * 0.22, 12)
      for rank = 0, 1 do
        for x = 0, w, 2 do
          local y = horizon - 13 + rank * 14 + math.sin(x / 34 + rank * 2) * 8
          rect(rank == 0 and 3 or 1, rank == 0 and 0.32 or 0.95, x, y, 2, h - y)
        end
      end
      for i = 0, math.ceil(w / 17) do
        pine(i * 17 + 4, horizon + 5 + i % 3 * 3, 3 + i % 2, 3, 0.5)
        pine(i * 17 + 3, horizon + 2 + i % 3 * 3, 2 + i % 2, 1, 0.9)
      end
      -- Finite walls and generous slots leave snow between every cottage.
      for rank = 0, 1 do
        local pitch = rank == 0 and 58 or 82
        local bw = rank == 0 and 22 or 32
        local bh = rank == 0 and 14 or 21
        local base = math.floor(h * (rank == 0 and 0.70 or 0.88))
        for i = -1, math.ceil(w / pitch) do
          local x = i * pitch + (rank == 0 and 9 or 37)
          local eave, peak = base - bh, base - bh - math.floor(bw * 0.42)
          rect(3, 0.22, x - 4, base + 1, bw + 13, 3)
          rect(3, 0.92, x, eave, bw, bh)
          rect(4, 0.55, x + bw - 6, eave, 6, bh)
          shade(paper, 4, 0.9)
          poly("fill", x - 3, eave, x + bw / 2, peak, x + bw + 3, eave)
          stroke(1, 1, x - 3, eave - 1, x + bw / 2, peak - 2, 3)
          stroke(1, 1, x + bw / 2, peak - 2, x + bw + 2, eave - 1, 3)
          rect(1, 1, x - 2, eave, bw + 4, 2)
          rect(4, 0.8, x + bw - 9, peak + 2, 4, 7)
          rect(1, 1, x + bw - 10, peak + 1, 6, 2)
          for col = 0, 1 do
            local wx = x + 4 + col * (bw - 11)
            rect(4, 0.8, wx - 1, eave + 5, 5, 6)
            rect(1, 0.82 + 0.12 * wave(2, i / 7), wx, eave + 6, 3, 4)
          end
          rect(4, 0.8, x + bw / 2 - 2, base - 8, 4, 8)
          rect(1, 1, x - 2, base - 1, bw + 4, 2)
          for k = 0, 3 do
            local age = (phase * 8 + k / 4 + i * 0.13) % 1
            ball(1, (1 - age) * 0.38, x + bw - 7 + age * 9, peak - age * 19, 1 + age * 3)
          end
        end
      end
      for i = 0, math.ceil(w / 67) do
        pine(i * 67 + 8, h - 2, 5, 4, 0.7)
        pine(i * 67 + 7, h - 5, 4, 1, 0.94)
      end
      for depth = 1, 2 do
        for i = 0, math.floor(w * h / 850) do
          local y = (phase * (h + 10) * (depth + 2) + hash(i, depth)) % (h + 10) - 5
          local x = (hash(i, depth + 5) + wave(2, i / 7) * 4) % w
          rect(1, depth == 1 and 0.45 or 0.9, x, y, depth, depth)
        end
      end

    elseif pattern == "NIGHT" then
      local water = math.floor(h * 0.69)
      haze(2, water, 0, 0.3)
      stars(math.floor(w * water / 230), water - 12, 4)
      local mx, my = w * 0.28, h * 0.22
      ball(4, 0.045, mx, my, 23)
      ball(4, 0.06, mx, my, 18)
      ball(4, 0.95, mx, my, 11)
      ball(2, 0.25, mx - 3, my + 3, 3)
      ball(2, 0.2, mx + 4, my - 4, 2)
      for rank = 0, 1 do
        for x = 0, w, 2 do
          local y = water - 9 + rank * 9 - math.abs(math.sin(x / 38 + rank * 1.8)) * (19 - rank * 4)
          rect(rank == 0 and 2 or 1, 1, x, y, 2, water - y)
        end
      end
      rect(2, 0.5, 0, water, w, h - water)
      for y = water + 3, h - 5, 3 do
        local depth = (y - water) / math.max(1, h - water)
        local width = 4 + depth * 24
        rect(4, 0.35 * (1 - depth * 0.6), mx - width / 2 + wave(3, y / 17) * 3, y, width, 1)
      end
      ripples(water + 2, h, 3, 0.28, 20)
      for i = 0, math.ceil(w / 19) do
        if i % 7 < 2 or i * 19 > w * 0.83 then pine(i * 19, h - 2, 5 + i % 3, 1, 1) end
      end
      local shooting = (phase * 2 + 0.18) % 1
      if shooting < 0.075 then
        local x, y = w * 0.60 + shooting * 230, h * 0.10 + shooting * 120
        stroke(4, 0.45, x - 7, y - 4, x, y, 1)
        rect(4, 0.9, x, y, 1, 1)
      end

    elseif pattern == "90S" or pattern == "90S_PRISM" then
      -- Keep the public four-colour ramp; print accents belong only to these scenes.
      local c = paper.palette
      local mono = true
      for i = 1, 4 do
        if math.max(c[i][1], c[i][2], c[i][3]) - math.min(c[i][1], c[i][2], c[i][3]) > 4 then mono = false end
      end
      paper = { palette = { c[1], c[2], c[3], c[4],
        mono and { 244, 244, 244 } or { 255, 248, 224 },
        mono and { 186, 186, 186 } or { 255, 216, 87 },
        mono and { 26, 26, 26 } or { 25, 21, 38 } } }
      local function polygon(tone, alpha, ...)
        local points = { ... }
        for i = 1, #points do points[i] = math.floor(points[i]) end
        shade(paper, tone, alpha)
        poly("fill", unpack(points))
      end
      local function point(x, y, angle, u, v)
        return math.floor(x + math.cos(angle) * u - math.sin(angle) * v),
          math.floor(y + math.sin(angle) * u + math.cos(angle) * v)
      end
      local function arc(x, y, radius, angle, sweep, tone, width)
        local reach = radius + width + 1
        if x + reach < 0 or x - reach > w or y + reach < 0 or y - reach > h then return end
        local count = math.ceil(radius * math.abs(sweep))
        for i = 0, count - 1 do
          local a, b = angle + sweep * i / count, angle + sweep * (i + 1) / count
          stroke(tone, 1, x + math.cos(a) * radius, y + math.sin(a) * radius,
            x + math.cos(b) * radius, y + math.sin(b) * radius, width)
        end
      end
      local function triangle(x, y, size, angle, tone, texture)
        local ax, ay = point(x, y, angle, -size * 0.55, -size * 0.45)
        local bx, by = point(x, y, angle, size * 0.65, -size * 0.15)
        local cx, cy = point(x, y, angle, -size * 0.15, size * 0.65)
        -- Include the offset shadow, outline and small printed curls in the bounds.
        if math.max(ax, bx, cx) < -6 or math.min(ax, bx, cx) > w + 6
          or math.max(ay, by, cy) < -6 or math.min(ay, by, cy) > h + 6 then return end
        polygon(7, 1, ax + 3, ay + 4, bx + 3, by + 4, cx + 3, cy + 4)
        polygon(tone, 1, ax, ay, bx, by, cx, cy)
        stroke(7, 1, ax, ay, bx, by, 1)
        stroke(7, 1, bx, by, cx, cy, 1)
        stroke(7, 1, cx, cy, ax, ay, 1)
        if texture then
          for u = 0.15, 0.8, 0.2 do
            for v = 0.15, 0.8 - u, 0.2 do
              local px, py = ax + (bx - ax) * u + (cx - ax) * v,
                ay + (by - ay) * u + (cy - ay) * v
              arc(px, py, 2, (u + v) * 14, math.pi, 7, 1)
            end
          end
        end
      end
      local function bar(x, y, length, angle, tone, stripes)
        local ax, ay = point(x, y, angle, -length / 2, -3)
        local bx, by = point(x, y, angle, length / 2, -3)
        local cx, cy = point(x, y, angle, length / 2, 3)
        local dx, dy = point(x, y, angle, -length / 2, 3)
        if math.max(ax, bx, cx, dx) < -6 or math.min(ax, bx, cx, dx) > w + 6
          or math.max(ay, by, cy, dy) < -6 or math.min(ay, by, cy, dy) > h + 6 then return end
        polygon(7, 1, ax + 3, ay + 3, bx + 3, by + 3, cx + 3, cy + 3, dx + 3, dy + 3)
        polygon(tone, 1, ax, ay, bx, by, cx, cy, dx, dy)
        stroke(7, 1, ax, ay, bx, by, 1)
        stroke(7, 1, dx, dy, cx, cy, 1)
        if stripes then
          for u = -length / 2 + 3, length / 2 - 3, 5 do
            local sx, sy = point(x, y, angle, u, -2)
            local ex, ey = point(x, y, angle, u - 2, 2)
            stroke(7, 1, sx, sy, ex, ey, 2)
          end
        end
      end
      local function zigzag(x, y, tone, size)
        if x + size * 5 + 5 < 0 or x > w or y + size + 5 < 0 or y > h then return end
        for i = 0, 4 do
          stroke(7, 1, x + i * size + 2, y + i % 2 * size + 2,
            x + (i + 1) * size + 2, y + (i + 1) % 2 * size + 2, 3)
        end
        for i = 0, 4 do
          stroke(tone, 1, x + i * size, y + i % 2 * size,
            x + (i + 1) * size, y + (i + 1) % 2 * size, 2)
        end
      end
      -- An asymmetric print repeat, not a lattice of identical icon cells.
      for row = -1, math.ceil(h / 160) do
        for col = -1, math.ceil(w / 176) do
          local ox, oy = col * 176 + row % 2 * 88, row * 160
          local bob = math.floor(wave(1, col * 0.13 + row * 0.19) * 2)
          local drift = math.floor(wave(2, col * 0.21 + row * 0.11) * 2)
          if pattern == "90S" then
            triangle(ox + 24 + bob, oy + 28, 39, -0.25, 5, true)
            triangle(ox + 141, oy + 5 + drift, 28, 0.68, 3, false)
            triangle(ox + 47, oy + 127 + bob, 28, -1.1, 3, false)
            arc(ox + 87, oy + 18, 14, -0.3 + wave(1) * 0.08, math.pi * 1.35, 7, 5)
            arc(ox + 87, oy + 18, 14, -0.3 + wave(1) * 0.08, math.pi * 1.35, 6, 3)
            arc(ox + 8, oy + 91, 13, 0.4, math.pi * 1.1, 7, 5)
            arc(ox + 8, oy + 91, 13, 0.4, math.pi * 1.1, 6, 3)
            bar(ox + 86 + drift, oy + 79, 30, -0.65, 2, false)
            bar(ox + 152, oy + 66 + bob, 32, 0.93, 5, true)
            triangle(ox + 120 + bob, oy + 129, 36, 1.48, 5, true)
            zigzag(ox + 111, oy + 43 + drift, 2, 4)
            for i = 0, 13 do
              local x = ox + 23 + i * 2
              local y = oy + 67 + math.floor(math.sin(i * 0.72) * 3)
              rect(7, 1, x, y, 2, 2)
            end
            arc(ox + 156, oy + 124, 9, -1.3, math.pi * 1.2, 7, 2)
            ball(7, 1, ox + 60, oy + 43, 2)
            ball(7, 1, ox + 107, oy + 98, 2)
            ball(7, 1, ox + 24, oy + 148, 2)
            rect(6, 1, ox + 69, oy + 105, 2, 4)
          else
            -- PRISM trades scattered motifs for angular folds and overlapping rings.
            polygon(3, 0.18, ox - 10, oy + 14, ox + 63, oy - 14,
              ox + 75, oy + 10, ox + 2, oy + 38)
            polygon(2, 0.16, ox + 95, oy + 149, ox + 178, oy + 108,
              ox + 188, oy + 127, ox + 105, oy + 168)
            triangle(ox + 21, oy + 18 + bob, 48, 2.5, 3, false)
            triangle(ox + 25, oy + 28 + bob, 27, 2.5, 2, false)
            arc(ox + 128 + drift, oy + 26, 22, 0, tau, 7, 6)
            arc(ox + 128 + drift, oy + 26, 22, 0, tau, 6, 4)
            bar(ox + 130, oy + 42 + bob, 44, -0.55, 5, true)
            triangle(ox + 77 + bob, oy + 114, 49, -0.77, 2, false)
            triangle(ox + 72 + bob, oy + 102, 30, -0.77, 3, false)
            bar(ox + 24, oy + 89 + drift, 31, -1.08, 5, true)
            zigzag(ox + 119, oy + 102 + drift, 6, 5)
            arc(ox + 169, oy + 80, 16, 1.4, math.pi * 1.4, 7, 5)
            arc(ox + 169, oy + 80, 16, 1.4, math.pi * 1.4, 3, 3)
            for i = 0, 2 do
              stroke(5, 1, ox + 69 + i * 4, oy + 24, ox + 63 + i * 4, oy + 36, 1)
            end
            ball(5, 1, ox + 104, oy + 69, 2)
            ball(7, 1, ox + 47, oy + 66, 2)
            rect(2, 1, ox + 144, oy + 143, 3, 4)
            rect(6, 1, ox + 13, oy + 143, 4, 2)
          end
        end
      end

    elseif pattern == "DESERT" then
      local horizon = math.floor(h * 0.46)
      haze(2, horizon, 0.1, 0.3)
      ball(2, 0.3, w * 0.72, horizon - 15, 24)
      ball(1, 1, w * 0.72, horizon - 15, 16)
      for rank = 0, 3 do
        local base = horizon + rank * (h - horizon) / 4
        for x = 0, w, 2 do
          local y = base + math.sin(x / (43 - rank * 5) + rank * 2) * (7 + rank * 3)
          rect(rank < 2 and 2 or 3, 0.7 + rank * 0.08, x, y, 2, h - y)
          rect(1, 0.6 - rank * 0.09, x, y, 2, 1)
          if rank > 1 and x % 8 == 0 then rect(4, 0.14, x, y + 6, 5, 1) end
        end
      end
      for i = 0, math.ceil(w / 78) do
        local x, y = i * 78 + 17, h * 0.76 + (i % 2) * 8
        rect(4, 0.9, x, y - 21, 4, 21)
        rect(3, 0.95, x + 1, y - 20, 1, 19)
        stroke(4, 0.9, x - 5, y - 16, x - 5, y - 9, 3)
        stroke(4, 0.9, x - 5, y - 9, x, y - 9, 3)
        stroke(4, 0.9, x + 8, y - 19, x + 8, y - 12, 3)
        stroke(4, 0.9, x + 3, y - 12, x + 8, y - 12, 3)
        rect(4, 0.25, x - 1, y, 18, 2)
      end
      for i = 0, 22 do
        local x = (hash(i, 2) + phase * (w + 30) * 2) % (w + 30) - 15
        local y = horizon + hash(i, 3) % math.max(1, h - horizon)
        rect(1, 0.18 + 0.12 * wave(2, i / 7), x, y, 3 + i % 6, 1)
      end
      for i = 0, math.ceil(w / 37) do
        local x, y = i * 37 + 9, h - 6 - i % 3 * 5
        rect(4, 0.4, x, y, 5, 2)
        rect(2, 1, x, y - 1, 3, 1)
      end

    elseif pattern == "VOLCANO" then
      local floorY = math.floor(h * 0.78)
      haze(2, floorY, 0.06, 0.64)
      local vx, crater = w * 0.62, h * 0.36
      for i = 0, 6 do
        local age = (phase * 2 + i / 7) % 1
        local x, y = vx + age * 20 + wave(1, i / 9) * 2, crater - age * h * 0.4
        ball(2, (1 - age) * 0.32, x, y, 6 + age * 12)
      end
      for x = 0, w, 2 do
        local distance = math.abs(x - vx)
        local y = crater + math.max(0, distance - 9) * 0.62 + math.sin(x / 8) * 2
        rect(1, 1, x, y, 2, floorY - y + 10)
        if distance < 11 then rect(3, 0.95, x, y, 2, 3) end
      end
      -- A branching lava flow joins the crater to the foreground pool.
      for y = math.floor(crater) + 3, floorY do
        local depth = (y - crater) / math.max(1, floorY - crater)
        local x = vx - depth * 21 + math.sin(depth * 9) * 4
        rect(2, 1, x - 3, y, 8 + depth * 7, 1)
        rect(3, 0.95, x - 1, y, 4 + depth * 4, 1)
        rect(4, 0.5 + 0.2 * wave(3, depth), x, y, 1 + depth * 2, 1)
      end
      rect(3, 1, 0, floorY, w, h - floorY)
      ripples(floorY, h, 4, 0.65, 30)
      for x = 0, w, 2 do
        local y = h - 6 - (math.sin(x / 17) + 1) * 4
        rect(1, 1, x, y, 2, h - y)
        rect(2, 1, x, y, 2, 2)
      end
      for i = 0, 24 do
        local age = (phase * (2 + i % 3) + i * 0.173) % 1
        local x = (hash(i, 5) + age * 15) % w
        local y = floorY - age * (floorY + 5)
        rect(4, (1 - age) * 0.85, x, y, 1, i % 4 == 0 and 2 or 1)
      end

    elseif pattern == "SPACE" then
      -- A broad, dim nebula and a shaded ringed planet; the centre stays quiet.
      for x = 0, w, 3 do
        local cy = h * 0.42 + math.sin(x / 43) * 13
        for band = -3, 3 do
          rect(2, 0.06 + (3 - math.abs(band)) * 0.07, x, cy + band * 7, 3, 8)
        end
      end
      stars(math.floor(w * h / 230), h, 4)
      local px, py, radius = w * 0.68, h * 0.56, math.max(9, math.min(25, h * 0.2))
      local function ring(front)
        for x = -radius * 1.8, radius * 1.8 do
          local u = x / (radius * 1.8)
          local y = -x * 0.25 + (front and 1 or -1) * math.sqrt(math.max(0, 1 - u * u)) * radius * 0.32
          rect(3, 0.8, px + x, py + y, 1, 2)
          rect(4, 0.6, px + x, py + y - 1, 1, 1)
        end
      end
      ring(false)
      ball(3, 1, px, py, radius)
      for dy = -radius, radius do
        local half = math.floor(math.sqrt(math.max(0, radius * radius - dy * dy)))
        if half > 0 then
          local band = math.sin(dy / 4 + wave(1) * 0.15)
          rect(4, 0.12 + (band + 1) * 0.10, px - half, py + dy, half * 2, 1)
          local shadow = half * (0.50 + dy / radius * 0.2)
          rect(2, 0.8, px + half - shadow, py + dy, shadow, 1)
          rect(1, 0.55, px + half - shadow / 2, py + dy, shadow / 2, 1)
        end
      end
      ring(true)
      ball(2, 1, w * 0.18, h * 0.22, 7)
      ball(3, 0.8, w * 0.18 - 2, h * 0.22 - 2, 4)
      local comet = (phase + 0.2) % 1
      if comet < 0.15 then
        local x, y = w * 0.1 + comet * w * 4, h * 0.08 + comet * h
        for k = 0, 9 do rect(4, (1 - k / 10) * 0.65, x - k * 2, y - k, 2, 1) end
      end

    elseif pattern == "SAKURA" then
      local water = math.floor(h * 0.65)
      rect(2, 0.25, 0, 0, w, water)
      ball(light, 0.9, w * 0.69, h * 0.30, 16)
      for x = 0, w, 2 do
        local y = water - 7 - math.sin(x / 32) * 5
        rect(3, 0.28, x, y, 2, water - y)
      end
      rect(3, 0.5, 0, water, w, h - water)
      for y = water + 3, h, 4 do
        local width = 15 + (y - water) * 0.3
        rect(light, 0.45, w * 0.69 - width / 2 + wave(3, y / 22) * 3, y, width, 1)
      end
      ripples(water + 2, h, light, 0.35, 22)
      -- The tree grows from the near bank; distant crowns soften the far shore.
      for i = 0, math.ceil(w / 65) do
        broadleaf(i * 65 + 18, water - 1, h / 144 * 0.3,
          i % 2 == 0 and -1 or 1, true, 0.18)
      end
      for x = 0, w, 2 do
        local y = h - 7 + math.sin(x / 24) * 3
        rect(ink, 0.65, x, y, 2, h - y)
        rect(leaf, 0.8, x, y, 2, 2)
      end
      local treeSize = math.max(0.4, math.min(w / 160, h / 144))
      broadleaf(w * 0.26, h - 5, treeSize * 1.06, 1, true, 1)
      for i = 0, 19 do
        local age = (phase * (2 + i % 2) + i * 0.173) % 1
        local y = age * (h + 12) - 6
        local x = (hash(i, 7) + age * 28 + wave(3, i / 7) * 4) % w
        rect(leaf, 0.95, x, y, 2, 1 + i % 2)
        rect(light, 0.65, x, y, 1, 1)
      end

    elseif pattern == "AURORA" then
      local snow = math.floor(h * 0.8)
      stars(math.floor(w * snow / 270), snow, 4)
      for band = 0, 2 do
        for x = 0, w, 2 do
          local bend = math.sin(x / 39 + phase * tau + band * 1.5)
          local bottom = h * (0.25 + band * 0.11) + bend * 13
          local height = 17 + 9 * math.sin(x / 23 + phase * tau * 2 + band)^2
          for dy = 0, height, 2 do
            local fade = (1 - dy / height)^2
            rect(3 + (band % 2), fade * (0.22 + 0.12 * math.sin(x / 9 + band)^2), x, bottom - dy, 2, 2)
          end
          rect(3, 0.3, x, bottom, 2, 1)
        end
      end
      for rank = 0, 1 do
        for x = 0, w, 2 do
          local peak = math.abs(math.sin(x / 39 + rank * 2)) * (13 + rank * 6)
          local y = snow + rank * 10 - peak
          rect(rank == 0 and 2 or 1, 1, x, y, 2, h - y)
          if rank == 0 and peak > 10 then rect(4, 0.55, x, y, 2, 2) end
        end
      end
      for x = 0, w, 2 do
        local y = h - 10 + math.sin(x / 40) * 4
        rect(2, 1, x, y, 2, h - y)
        rect(3, 0.25, x, y, 2, 1)
      end
      for i = 0, math.ceil(w / 31) do pine(i * 31 + 6, h, 4 + i % 2, 1, 1) end

    elseif pattern == "STORM" then
      local water = math.floor(h * 0.75)
      rect(3, 0.52, 0, 0, w, h)
      for rank = 0, 1 do
        local span = w + 90
        for i = 0, math.ceil(w / 50) + 1 do
          local x = (i * span / (math.ceil(w / 50) + 2) - phase * span * (rank + 1)) % span - 60
          cloud(x, 11 + rank * 18, 5, rank == 0 and 4 or 3, rank == 0 and 0.45 or 0.95)
        end
      end
      for x = 0, w, 2 do
        local y = water - 12 + math.sin(x / 24) * 6
        rect(3, 0.75, x, y, 2, water - y)
      end
      rect(4, 0.5, 0, water, w, h - water)
      ripples(water, h, 2, 0.4, 35)
      -- Brief distant lightning, twice per loop; no whole-screen strobe.
      local flash = (phase * 2 + 0.23) % 1
      if flash < 0.012 or (flash > 0.018 and flash < 0.023) then
        local x, y = w * 0.72, h * 0.22
        stroke(1, 0.95, x, y, x - 7, y + 14, 2)
        stroke(1, 0.95, x - 7, y + 14, x + 1, y + 13, 2)
        stroke(1, 0.95, x + 1, y + 13, x - 10, y + 33, 1)
        rect(1, 0.08, 0, h * 0.3, w, h * 0.4)
      end
      for depth = 1, 2 do
        for i = 0, math.floor(w * h / 650) do
          local age = (phase * (12 + depth * 6) + i * 0.137) % 1
          local y = age * (h + 16) - 8
          local x = (hash(i, depth) - age * 24) % (w + 12) - 6
          stroke(1, 0.13 + depth * 0.12, x, y, x - 2, y + 3 + depth * 2, 1)
        end
      end
      for i = 0, 13 do
        local age = (phase * 12 + i * 0.17) % 1
        if age < 0.35 then
          local x, y = hash(i, 2) % w, water + hash(i, 3) % math.max(1, h - water)
          rect(1, (0.35 - age) * 0.9, x - age * 8, y, 1 + age * 16, 1)
        end
      end
      for x = 0, w, 2 do
        local y = h - 7 + math.sin(x / 17) * 4
        rect(4, 1, x, y, 2, h - y)
      end
      for i = 0, math.ceil(w / 38) do
        local x = i * 38 + 4
        stroke(4, 0.9, x, h, x + 4, h - 16, 1)
        stroke(4, 0.9, x + 3, h - 7, x + 10, h - 15, 1)
      end

    elseif pattern == "CIRCUIT" then
      for y = 0, h, 4 do rect(2, 0.24, 0, y, w, 1) end
      -- Each charge follows the exact copper path, including both bends.
      for row = 0, math.ceil(h / 40) do
        for col = 0, math.ceil(w / 64) do
          local x, y = col * 64 - 12, row * 40 + 10
          local bend = 12 + (row + col) % 3 * 6
          local turn = (row + col) % 2 == 0 and 10 or -10
          stroke(3, 0.46, x, y, x + bend, y, 1)
          stroke(3, 0.46, x + bend, y, x + bend, y + turn, 1)
          stroke(3, 0.46, x + bend, y + turn, x + 51, y + turn, 1)
          stroke(2, 0.9, x, y + 3, x + bend - 3, y + 3, 1)
          for _, pad in ipairs({{x, y}, {x + 51, y + turn}}) do
            rect(3, 0.7, pad[1] - 2, pad[2] - 2, 5, 5)
            rect(1, 1, pad[1] - 1, pad[2] - 1, 3, 3)
          end
          local length = 51 + math.abs(turn)
          local position = (phase * 4 + (row * 3 + col) * 0.13) % 1 * length
          local fade = math.min(1, position / 8, (length - position) / 8)
          for tail = 0, 4 do
            local d = position - tail * 2
            if d >= 0 then
              local px, py
              if d <= bend then px, py = x + d, y
              elseif d <= bend + math.abs(turn) then px, py = x + bend, y + (d - bend) * (turn > 0 and 1 or -1)
              else px, py = x + d - math.abs(turn), y + turn end
              rect(4, (0.9 - tail * 0.17) * fade, px, py, 1, 1)
            end
          end
        end
      end
      for row = 0, math.ceil(h / 80) do
        for col = 0, math.ceil(w / 96) do
          local x, y = col * 96 + 34, row * 80 + 43
          for pin = 0, 3 do
            rect(3, 0.8, x - 3, y + 2 + pin * 4, 3, 2)
            rect(3, 0.8, x + 20, y + 2 + pin * 4, 3, 2)
          end
          rect(3, 0.65, x, y, 20, 18)
          rect(1, 1, x + 1, y + 1, 18, 16)
          rect(2, 1, x + 3, y + 3, 14, 12)
          rect(3, 0.45, x + 6, y + 7, 8, 1)
          rect(3, 0.4, x + 6, y + 10, 5, 1)
          rect(4, 0.35 + 0.3 * wave(2, row / 5 + col / 7), x + 3, y + 3, 2, 2)
        end
      end
      for i = 0, math.ceil(w / 37) do
        local x, y = i * 37 + 5, h - 8
        rect(3, 0.45, x, y, 8, 4)
        rect(1, 1, x + 2, y + 1, 4, 2)
      end

    elseif pattern == "TRAIN" then
      local sill = math.floor(h * 0.86)
      rect(2, 0.28, 0, 0, w, sill)
      ball(1, 0.95, w * 0.76, h * 0.23, 11)
      -- Each layer translates as one periodic landscape, preserving spacing.
      for rank = 0, 2 do
        local period = rank == 0 and 240 or (rank == 1 and 180 or 128)
        local drift = phase * period * (rank + 1)
        for x = 0, w, 2 do
          local u = (x + drift) / period * tau
          local peak = (math.cos(u) * 0.5 + 0.5) * (rank == 0 and 24 or 13)
          local y = h * (0.57 + rank * 0.10) - peak - math.abs(math.sin(u * 2)) * 5
          rect(rank == 0 and 3 or 2 + rank % 2, 0.40 + rank * 0.2, x, y, 2, sill - y)
          if rank == 0 and peak > 19 then rect(1, 0.8, x, y, 2, 3) end
        end
      end
      local spacing, drift = 112, phase * 112 * 6
      for i = -1, math.ceil(w / spacing) + 1 do
        local x = i * spacing - drift % spacing
        local y = h * 0.72
        rect(3, 0.9, x + 28, y - 12, 20, 12)
        shade(paper, 4, 0.75)
        poly("fill", x + 25, y - 12, x + 38, y - 21, x + 51, y - 12)
        rect(1, 0.9, x + 31, y - 9, 3, 3)
        rect(4, 0.75, x + 40, y - 8, 4, 8)
        pine(x + 68, y + 4, 4, 3, 0.8)
      end
      for i = -1, math.ceil(w / 20) + 1 do
        local x = i * 20 - (phase * 20 * 48) % 20
        rect(4, 0.6, x, sill - 10, 2, 10)
      end
      rect(3, 0.95, 0, sill - 7, w, 2)
      local poleSpace = 144
      local offset = math.floor(phase * poleSpace * 12) % poleSpace
      for i = -1, math.ceil(w / poleSpace) + 1 do
        local x = i * poleSpace - offset
        for dx = 0, poleSpace, 2 do
          local sag = math.sin(dx / poleSpace * math.pi) * 8
          rect(4, 0.6, x + dx, 15 + sag, 2, 1)
        end
        rect(4, 0.95, x, 9, 3, sill - 9)
        rect(4, 0.95, x - 5, 13, 13, 2)
        rect(2, 0.9, x - 4, 11, 2, 2)
        rect(2, 0.9, x + 6, 11, 2, 2)
      end
      rect(4, 1, 0, sill, w, h - sill)
      rect(3, 1, 0, sill, w, 3)
      rect(2, 0.8, 0, sill + 3, w, 1)
      rect(4, 1, 0, 0, w, 5)
      rect(3, 0.9, 0, 5, w, 2)
      shade(paper, 1, 0.1)
      poly("fill", w * 0.12, 7, w * 0.20, 7, w * 0.42, sill, w * 0.34, sill)

    elseif pattern == "CASTLE" then
      rect(3, 1, 0, 0, w, h)
      for row = 0, math.ceil(h / 12) do
        for col = -1, math.ceil(w / 26) do
          local x, y = col * 26 + row % 2 * 13, row * 12
          rect(4, 0.4, x, y, 26, 12)
          rect(2, 0.12 + hash(col, row) % 5 * 0.045, x + 1, y + 1, 24, 10)
          rect(1, 0.10, x + 2, y + 1, 22, 1)
        end
      end
      -- A deep stone arch, moonlit landscape and foreground flagstones.
      local cx, radius = w * 0.57, math.max(10, math.min(26, w * 0.22))
      local top, bottom = h * 0.20, h * 0.70
      for x = cx - radius - 5, cx + radius + 5 do
        local dx = (x - cx) / (radius + 5)
        local y = top + radius - math.sqrt(math.max(0, 1 - dx * dx)) * (radius + 5)
        rect(4, 0.95, x, y, 1, bottom - y + 4)
      end
      for x = cx - radius, cx + radius do
        local dx = (x - cx) / radius
        local y = top + radius - math.sqrt(math.max(0, 1 - dx * dx)) * radius
        rect(2, 0.95, x, y, 1, bottom - y)
      end
      for stone = 0, 8 do
        local angle = math.pi + stone / 8 * math.pi
        stroke(2, 0.7, cx + math.cos(angle) * (radius + 4),
          top + radius + math.sin(angle) * (radius + 4),
          cx + math.cos(angle) * (radius + 1),
          top + radius + math.sin(angle) * (radius + 1), 2)
      end
      ball(1, 0.9, cx + radius * 0.37, top + radius * 0.93, 6)
      for x = cx - radius, cx + radius do
        local y = bottom - 10 - math.sin((x - cx) / 12) * 4
        rect(3, 0.9, x, y, 1, bottom - y)
      end
      rect(4, 0.95, cx - 1, top, 2, bottom - top)
      rect(4, 0.9, cx - radius, bottom - 18, radius * 2, 2)
      rect(2, 0.9, cx - radius - 6, bottom + 2, radius * 2 + 12, 4)
      for side = 0, 1 do
        local x = cx + (side == 0 and -radius - 7 or radius + 4)
        for y = top + radius, bottom, 9 do rect(2, 0.55, x, y, 3, 7) end
      end
      local floorY = math.floor(h * 0.85)
      rect(4, 0.55, 0, floorY, w, h - floorY)
      for y = floorY + 2, h, 7 do
        rect(2, 0.3, 0, y, w, 1)
        for x = 0, w, 32 do rect(4, 0.45, x + ((y - floorY) % 2) * 16, y, 1, 7) end
      end
      shade(paper, 1, 0.07)
      poly("fill", cx - radius + 4, floorY, cx + radius - 4, floorY,
        cx + radius + 15, h, cx - radius - 15, h)
      for side = 0, 1 do
        local x, y = w * (side == 0 and 0.13 or 0.88), h * 0.52
        local bannerTop = h * 0.13
        rect(4, 0.9, x - 7, bannerTop, 14, h * 0.22)
        rect(2, 0.6, x - 7, bannerTop, 2, h * 0.22)
        rect(2, 0.6, x + 5, bannerTop, 2, h * 0.22)
        rect(2, 0.95, x - 9, bannerTop - 2, 18, 2)
        shade(paper, 1, 0.55)
        poly("fill", x, bannerTop + 8, x + 3, bannerTop + 12,
          x, bannerTop + 16, x - 3, bannerTop + 12)
        local flick = wave(13, side / 3) + wave(21, side / 7) * 0.4
        ball(1, 0.035 + flick * 0.008, x, y - 3, 22)
        ball(1, 0.07 + flick * 0.01, x, y - 3, 13)
        ball(1, 0.08 + flick * 0.01, x, y - 3, 7)
        rect(4, 1, x - 2, y + 2, 4, 12)
        rect(4, 1, x - 4, y + 2, 8, 3)
        for dy = 0, 10 do
          local width = math.max(1, 5 - dy * 0.45)
          rect(2, 1, x - width / 2 + math.floor(flick * dy / 12), y - dy, width, 1)
          if dy < 6 then rect(1, 1, x, y - dy, 2, 1) end
        end
      end
      for i = 0, 5 do
        local age = (phase * 2 + i / 6) % 1
        rect(1, 0.3 * math.sin(age * math.pi), cx - radius + hash(i, 1) % (radius * 2), bottom + age * 15, 1, 1)
      end
    end
    love.graphics.setColor(0, 0, 0, 1)
  end

  -- Scenes draw past their own edges. On Gen 1 the UI canvas clips them; Gold
  -- composes states straight into a window-sized canvas, so each scene is
  -- painted on a canvas of its own size and blitted. Not a scissor: that is in
  -- window coordinates and hid every wallpaper on Gold.
  --
  -- Kept per size: one full-screen frame asks for up to four.
  local paperSurfaces, paperSurfaceN = {}, 0
  local function surfaceFor(w, h)
    local key = w .. "x" .. h
    local hit = paperSurfaces[key]
    if hit ~= nil then return hit or nil end
    if paperSurfaceN >= 4 then paperSurfaces, paperSurfaceN = {}, 0 end
    local ok, made = pcall(love.graphics.newCanvas, w, h)
    local canvas = (ok and made) or false
    if canvas then pcall(canvas.setFilter, canvas, "nearest", "nearest") end
    paperSurfaces[key] = canvas
    paperSurfaceN = paperSurfaceN + 1
    return canvas or nil
  end

  local function onOwnSurface(w, h, paint)
    local g = love.graphics
    local canvas = g.newCanvas and surfaceFor(w, h)
    if not canvas then return paint() end
    local previous = g.getCanvas and g.getCanvas() or nil
    local pushed = false
    local ok = pcall(function()
      -- a canvas does not reset the transform
      g.push()
      pushed = true
      g.origin()
      g.setCanvas(canvas)
      g.clear(0, 0, 0, 0)
      paint()
    end)
    -- Restore the caller even if the painter failed inside a panel.
    g.setCanvas(previous)
    if pushed then g.pop() end
    if ok then
      g.setColor(1, 1, 1, 1)
      if pcall(g.draw, canvas, 0, 0) then return end
    end
    paint()
  end

  -- A style may carry its own palette or pattern.
  local function reshade(paper, style)
    if not (style and paper and (style.palette or style.pattern)) then
      return paper
    end
    return {
      id = paper.id,
      pattern = style.pattern or paper.pattern,
      palette = style.palette or paper.palette,
    }
  end

  local function drawWallpaper(paper, w, h, style, tick)
    paper = reshade(paper, style)
    if paper.pattern == "PLAIN" or not paper.palette then return end
    local t = animateOn() and (tick or 0) or 0
    -- an artist's layers first: if they draw, the scene is not needed
    if style and (style.layers or style.image) then
      local drew = false
      onOwnSurface(w, h, function() drew = drawArt(style, w, h, t) end)
      if drew then return end
    end

    onOwnSurface(w, h, function()
      local k = math.max(1, math.floor(math.min(w / 160, h / 144)))
      local pushed = k > 1 and pcall(love.graphics.push)
      local scaled = pushed and pcall(love.graphics.scale, k, k)
      if pushed and not scaled then love.graphics.pop() end
      if not scaled then k = 1 end
      local ok, err = pcall(drawPattern, paper, w / k, h / k, t)
      if scaled then love.graphics.pop() end
      if not ok then error(err, 0) end
    end)
  end

  -- The seam other mods draw through (gen1recomp-gen3-dex): keep the names
  -- and signatures.

  mod.exports.paintWallpaper = drawWallpaper
  mod.exports.reshadeWallpaper = reshade

  local function newScreen(game)
    Boxes.ensure(game.save)

    local self = {
      game = game,
      isOpaque = true,   -- a full-screen replacement: nothing under it draws
      mode = "box",      -- "box" | "party"
      col = 0, row = 0,  -- zero-based, so the modulo wrap below is honest
      held = nil,        -- { mon = ..., from = "box"|"party" }
      notice = nil,
      noticeAt = 0,
      -- the cursor is on the box title; only reachable in "box" mode
      header = false,
      -- SORT's one-deep undo, kept while this screen is open
      sortUndo = nil,    -- { boxNum = ..., mons = { ... } }
      -- FIND's last query, re-run by FIND NEXT
      findQuery = nil,   -- { kind = "species"|"type"|"mark", value = ... }
      -- MARK MODE: A opens the marking window, B leaves the mode
      markMode = false,
      -- MOVE MANY: the ticked slots, and the one box they belong to
      manyBox = nil,
      many = {},
      markWindow = nil,  -- { mon = ..., cursor = 1 } while the window is open
      -- Wilds of Kanto's sprite per mon, or `false` for a miss. Weak keys, so a
      -- released Pokemon is not kept alive by its cache row.
      owSpriteCache = setmetatable({}, { __mode = "k" }),
    }

    -- Game:draw asks the top state for its size before anything is drawn.
    function self:uiSize()
      local L = layout(game)
      return L.w, L.h
    end

    -- FULL SCREEN on Gold: Game2 never asks for uiSize, but hands the window to
    -- a state that answers drawsWidescreen.
    function self:wantsFillScale()
      return fullOn() and not isGen2(game)
    end

    function self:drawsWidescreen()
      return isGen2(game) and fullOn()
    end

    function self:drawWidescreen(winW, winH)
      local L = layout(game)
      -- The only place that knows how a window point maps back onto this
      -- surface on Gold; read by toUI.
      self.touchXform = nil
      -- FULL fills the window; BIG, a fixed size, stays on whole pixels.
      local fit = math.min(winW / L.w, winH / L.h)
      local scale = L.full and fit or math.max(1, math.floor(fit))
      local ox = math.floor((winW - L.w * scale) / 2)
      local oy = math.floor((winH - L.h * scale) / 2)
      self.touchXform = { ox = ox, oy = oy, sx = scale, sy = scale }
      love.graphics.push()
      love.graphics.translate(ox, oy)
      love.graphics.scale(scale, scale)
      self:draw()
      love.graphics.pop()
    end

    -- Pointer events carry window units and the cells are laid out on this
    -- screen's own surface. On Gold drawWidescreen records the transform; on
    -- Gen 1 the renderer scales, and frameRects has its origin and draw scale.
    local function toUI(x, y)
      local t = self.touchXform
      if t and t.sx and t.sx > 0 and t.sy and t.sy > 0 then
        return (x - t.ox) / t.sx, (y - t.oy) / t.sy
      end
      local okR, Renderer = pcall(require, "src.render.Renderer")
      if not okR then return x, y end
      local ok, r = pcall(function() return Renderer:frameRects() end)
      if ok and type(r) == "table" and r.Ux and r.Ux > 0
         and r.Uy and r.Uy > 0 then
        return (x - (r.uox or 0)) / r.Ux, (y - (r.uoy or 0)) / r.Uy
      end
      -- no transform to be had: the raw point is right on an unscaled boot
      return x, y
    end
    self.toUI = toUI

    -- ------- the follower
    --
    -- A follower is spawned once and keeps the old species, palette and shininess
    -- when the party changes under it, so it is respawned on the way out.
    local function refreshFollower()
      local ow = game.overworld or game.world
      if not ow then return end

      -- The engine's own (Yellow's Pikachu, Gold's companion through the Gen 2
      -- adapter). viaMapLoad = false puts it behind the player, not under.
      local ok, Follower = pcall(require, "src.world.PikachuFollower")
      if ok and type(Follower) == "table"
          and type(Follower.onMapEntered) == "function" then
        pcall(Follower.onMapEntered, game, ow, nil, false)
      end

      -- Wilds of Kanto keeps its own trailing entities, so it has to be asked
      -- through its own export.
      local okHandle, handle = pcall(mod.find, "overworld_wild_spawns")
      if not okHandle or not handle or not handle.exports then return end
      local syncAll = handle.exports.syncAll
      if type(syncAll) ~= "function" then return end

      -- syncAll always acts as a map entry, and with no walked trail that parks
      -- the followers on the player's cell (issue #3). So the cells are remembered
      -- and given back, the way that mod's own placeTrailerAt sets them, only for
      -- a trailer that came back standing on the player.
      local before = {}
      if type(ow.pokepcTrailers) == "table" then
        for i, npc in ipairs(ow.pokepcTrailers) do
          if type(npc) == "table" then
            before[i] = { x = npc.cellX, y = npc.cellY, facing = npc.facing }
          end
        end
      end

      pcall(syncAll, game, ow)

      pcall(function()
        local player = ow.player
        if not player or type(ow.pokepcTrailers) ~= "table" then return end
        for i, npc in ipairs(ow.pokepcTrailers) do
          local was = before[i]
          if type(npc) == "table" and was and was.x and was.y
              and npc.cellX == player.cellX and npc.cellY == player.cellY then
            npc.cellX, npc.cellY = was.x, was.y
            npc.px = was.x * 16
            npc.py = was.y * 16 + (npc._wildsDrawBias or 0)
            npc.targetX, npc.targetY = nil, nil
            npc.moving = false
            npc.progress = 0
            npc.hopStep = nil
            if was.facing then npc.facing = was.facing end
            local cells = ow.pokepcTrailCells
            if type(cells) == "table" and type(cells[i]) == "table" then
              cells[i].x, cells[i].y = was.x, was.y
            end
          end
        end
      end)
    end

    -- By identity: any swap, deposit or withdrawal moves at least one table.
    local function partySnapshot()
      local out = {}
      for i, mon in ipairs(game.save.party or {}) do out[i] = mon end
      return out
    end

    local function partyChangedFrom(before)
      local now = game.save.party or {}
      if #now ~= #before then return true end
      for i = 1, #now do
        if now[i] ~= before[i] then return true end
      end
      return false
    end

    self.partyAtOpen = partySnapshot()

    function self:exit()
      -- not part of BOX HEALS: the follower is refreshed either way
      if partyChangedFrom(self.partyAtOpen or {}) then refreshFollower() end

      if not healing() then return end
      local gen2 = isGen2(game)
      for _, box in ipairs(Boxes.ensure(game.save)) do
        for _, mon in ipairs(box) do
          -- an old save's mon may miss the fields heal writes
          if gen2 then
            pcall(gen2Heal, game, mon)
          else
            pcall(Pokemon.heal, mon)
          end
        end
      end
    end

    -- Panels fill across first, then down. `self.panel` is the one the cursor is
    -- in and save.currentBox follows it, so every action works on that box.
    local function panelsShown(L)
      return (L.acrossN or 1) * (L.downN or 1)
    end

    local function panelOrigin(L, p)
      local across = L.acrossN or 1
      local c, r = p % across, math.floor(p / across)
      return L.gridX + c * (L.panelW or PANEL_W),
             L.gridY + r * (L.panelH or PANEL_H)
    end

    -- which box a panel is showing: the page starts at pageBox and runs on
    local function panelBox(p)
      local n = Boxes.COUNT or 12
      return ((self.pageBox or 1) - 1 + p) % n + 1
    end

    local function cols() return self.mode == "box" and COLS or PARTY_COLS end
    local function rows() return self.mode == "box" and ROWS or PARTY_ROWS end
    local function list()
      return self.mode == "box" and boxList(game) or game.save.party
    end
    local function capacity()
      return self.mode == "box" and Boxes.CAPACITY or Party.MAX
    end

    local function index() return self.row * cols() + self.col + 1 end

    local function say(text)
      self.notice = text
      self.noticeAt = love.timer and love.timer.getTime() or 0
    end

    -- The mon leaves its array at once, so every count on screen stays true.
    local function grab()
      local set, i = list(), index()
      local mon = set[i]
      if not mon then return end
      -- the party may not be emptied (bills_pc.asm refuses the last mon)
      if self.mode == "party" and #game.save.party <= 1 then
        say(Strings("THAT'S YOUR LAST ONE!"))
        return
      end
      -- Gen 2: a boxed mon has no party slot for its letter, so the vanilla PC
      -- refuses this too (src/core/gen2/Boxes.lua).
      if self.mode == "party" and isGen2(game) and monHoldsMail(mon) then
        say(Strings("Remove MAIL."))
        return
      end
      table.remove(set, i)
      -- the letters behind the departing mon shift up one slot
      if self.mode == "party" and isGen2(game) then
        local Mail = gen2Mail()
        if Mail then Mail.removeSlot(game.save, i) end
      end
      self.held = { mon = mon, from = self.mode }
    end

    -- box_struct carries no stat block, so a mon from an imported .sav reaches
    -- the party with mon.stats nil and the HP bar nil-indexes it.
    local function ensureStats(mon)
      if isGen2(game) then
        pcall(gen2EnsureStats, game, mon)
        return
      end
      pcall(Stats.ensure, defOf(game, mon), mon)
    end

    local function playLandingCry(mon)
      if not placeCryOn() then return end
      -- an egg has no voice yet, and the hatchling's cry names it (#8)
      if mon.isEgg then return end
      pcall(Sound.playCry, game.data, mon.species)
    end

    -- On an occupied slot the two trade places, as in Ruby. On an empty one the
    -- mon appends: a box is a compact array.
    local function place()
      local set, i = list(), index()
      local held = self.held.mon
      local sitting = set[i]
      if sitting then
        -- grab()'s MAIL guard again, for the mon this swap displaces
        if self.mode == "party" and isGen2(game) and monHoldsMail(sitting) then
          say(Strings("Remove MAIL."))
          return
        end
        set[i] = held
        if self.mode == "party" then
          ensureStats(held)
          -- The mon at slot i just left and `held` never carries mail, so the
          -- slot's letter is cleared rather than swapped.
          if isGen2(game) then
            local Mail = gen2Mail()
            if Mail then Mail.clear(game.save, i) end
          end
        end
        playLandingCry(held)
        self.held = { mon = sitting, from = self.mode }
        return
      end
      if #set >= capacity() then
        say(self.mode == "box" and Strings("THE BOX IS FULL!")
                                or Strings("YOUR PARTY IS FULL!"))
        return
      end
      if self.mode == "party" and isGen2(game) then
        gen2InsertPartySlot(game, #set + 1)
      end
      set[#set + 1] = held
      if self.mode == "party" then ensureStats(held) end
      playLandingCry(held)
      self.held = nil
    end

    -- Puts the carried mon back where it came from, else in the other pane, and
    -- refuses rather than overflowing a full box.
    local function stow()
      local held = self.held.mon
      local box, party = boxList(game), game.save.party
      local a, aCap, b, bCap
      if self.held.from == "box" then
        a, aCap, b, bCap = box, Boxes.CAPACITY, party, Party.MAX
      else
        a, aCap, b, bCap = party, Party.MAX, box, Boxes.CAPACITY
      end
      if #a < aCap then
        if a == party and isGen2(game) then gen2InsertPartySlot(game, #a + 1) end
        a[#a + 1] = held
        if a == party then ensureStats(held) end
        playLandingCry(held)
        self.held = nil
        return true
      end
      if #b < bCap then
        if b == party and isGen2(game) then gen2InsertPartySlot(game, #b + 1) end
        b[#b + 1] = held
        if b == party then ensureStats(held) end
        playLandingCry(held)
        self.held = nil
        return true
      end
      say(Strings("NO ROOM ANYWHERE!"))
      return false
    end

    -- Makes a box visible and puts the cursor in it. In FULL SCREEN the box may
    -- not be on the page, and setting currentBox alone would leave the cursor
    -- on another box.
    local function focusBox(boxNum)
      game.save.currentBox = boxNum
      local L = layout(game)
      if not L.full then return end
      local shown = panelsShown(L)
      -- already on the page: keep it; otherwise it becomes the first panel
      local page = self.pageBox or 1
      local at = (boxNum - page) % (Boxes.COUNT or 12)
      if at >= shown then
        self.pageBox = boxNum
        at = 0
      end
      self.panel = at
    end

    self.focusBox = function(n) return focusBox(n) end
    self.panelBox = function(p) return panelBox(p) end

    -- Moves everything ticked into the current box, in order, or nothing at all.
    local function moveTicked()
      if not self.manyBox then return end
      local from = game.save.boxes[self.manyBox] or {}
      local picked = {}
      for i in pairs(self.many) do picked[#picked + 1] = i end
      table.sort(picked)
      if #picked == 0 then
        say(Strings("TICK SOME FIRST."))
        return
      end
      local target = game.save.currentBox
      if target == self.manyBox then
        say(Strings("PICK ANOTHER BOX."))
        return
      end
      local into = game.save.boxes[target] or {}
      if #into + #picked > Boxes.CAPACITY then
        say(Strings("BOX %d HAS NO ROOM.", target))
        return
      end
      -- from the end backwards, so the earlier indices stay valid
      local moving = {}
      for k = #picked, 1, -1 do
        local mon = table.remove(from, picked[k])
        if mon then table.insert(moving, 1, mon) end
      end
      for _, mon in ipairs(moving) do into[#into + 1] = mon end
      game.save.boxes[target] = into
      self.many = {}
      self.manyBox = target
      say(Strings("MOVED %d TO BOX %d.", #moving, target))
    end

    local function changeBox(step)
      if self.mode ~= "box" then return end
      local n = Boxes.COUNT
      focusBox(((game.save.currentBox - 1 + step) % n) + 1)
    end

    -- A drag changes box where one box fills the grid. In FULL SCREEN it scrolls
    -- pageBox by a row of panels, on the axis that has more than one panel.
    self.touchScroll = function(dir, axis)
      -- a popup owns the finger as it owns the keys
      if self.news or self.paperPick or self.markWindow then
        local btn
        if self.news or axis == "x" then btn = dir > 0 and "right" or "left"
        else btn = dir > 0 and "down" or "up" end
        pcall(function() mod.input:tap(game, btn) end)
        return true
      end
      if self.mode ~= "box" then return false end
      local L = layout(game)
      if not L.full then
        local was = game.save.currentBox
        changeBox(dir)
        return game.save.currentBox ~= was
      end
      local across, down = L.acrossN or 1, L.downN or 1
      local wants = (down > 1 and "y") or (across > 1 and "x") or "y"
      if axis ~= wants then return false end
      local was = self.pageBox or 1
      local step = (wants == "y") and across or 1
      self.pageBox = ((was - 1 + dir * step) % Boxes.COUNT) + 1
      game.save.currentBox = panelBox(self.panel or 0)
      return self.pageBox ~= was
    end

    -- Walking off a panel steps to the next one, and off the last one scrolls
    -- the page of boxes.
    local function movePanel(dc, dr)
      local L = layout(game)
      local across, down = L.acrossN or 1, L.downN or 1
      local p = self.panel or 0
      local pc, pr = p % across, math.floor(p / across)
      if dc ~= 0 then
        pc = pc + dc
        if pc < 0 then
          self.pageBox = ((self.pageBox or 1) - 2) % (Boxes.COUNT) + 1
          pc = 0
        elseif pc >= across then
          self.pageBox = (self.pageBox or 1) % (Boxes.COUNT) + 1
          pc = across - 1
        end
      end
      if dr ~= 0 then
        pr = pr + dr
        -- a row of panels is `across` boxes
        if pr < 0 then
          self.pageBox = ((self.pageBox or 1) - 1 - across) % (Boxes.COUNT) + 1
          pr = 0
        elseif pr >= down then
          self.pageBox = ((self.pageBox or 1) - 1 + across) % (Boxes.COUNT) + 1
          pr = down - 1
        end
      end
      self.panel = pr * across + pc
      game.save.currentBox = panelBox(self.panel)
    end

    local function move(dc, dr)
      local L = layout(game)
      local c, r = self.col + dc, self.row + dr
      if L.full and self.mode == "box" then
        if dc ~= 0 and (c < 0 or c >= cols()) then
          movePanel(dc, 0)
          self.col = c < 0 and (cols() - 1) or 0
          return
        end
        if dr ~= 0 and (r < 0 or r >= rows()) then
          if dr < 0 then
            -- Up out of the top row is this panel's own name, not the panel above.
            self.header = true
            return
          end
          movePanel(0, dr)
          self.row = 0
          return
        end
        self.col = math.max(0, math.min(cols() - 1, c))
        self.row = math.max(0, math.min(rows() - 1, r))
        return
      end
      if self.mode == "box" and dc ~= 0 and (c < 0 or c >= cols()) then
        changeBox(dc)
        self.col = c < 0 and (cols() - 1) or 0
        return
      end
      if mod.options:get("wrap") then
        c = (c + cols()) % cols()
        r = (r + rows()) % rows()
      else
        c = math.max(0, math.min(cols() - 1, c))
        r = math.max(0, math.min(rows() - 1, r))
      end
      self.col, self.row = c, r
    end

    local function switchMode()
      self.mode = self.mode == "box" and "party" or "box"
      self.col, self.row = 0, 0
      -- the party pane has no header
      self.header = false
    end

    -- Gen 1's SummaryMenu pops itself; Gold's only calls onClose, and without
    -- one it stays on the stack forever (issue #5).
    local function showStats()
      local mon = self.held and self.held.mon or list()[index()]
      if not mon then return end
      if isGen2(game) then
        -- An engine build without the screen registered: do nothing.
        if not pcall(Screens.get, game, SCREEN_SUMMARY_GEN2) then return end
        Screens.push(game, SCREEN_SUMMARY_GEN2, {
          mon = mon,
          onClose = function() game.stack:pop() end,
        })
      else
        Screens.push(game, SCREEN_SUMMARY_GEN1, mon)
      end
    end

    -- Back, and only back: put down what is carried, then leave MARK MODE, then
    -- leave the screen.
    local function back()
      if self.held then
        if stow() then say(Strings("PUT IT BACK.")) end
      elseif self.markMode then
        self.markMode = false
      else
        game.stack:pop()
      end
    end

    -- ------- SORT and UNDO
    local function sortKey(mon, key)
      -- Sorting an egg by the hatchling's data would place it among its own
      -- species (#8). No key: it goes to the end.
      if mon.isEgg and key ~= "name" then return nil end
      if key == "dex" then
        local def = defOf(game, mon)
        return def and def.dex
      elseif key == "level" then
        return mon.level or 0
      elseif key == "name" then
        return nameOf(game, mon)
      elseif key == "type" then
        local def = defOf(game, mon)
        return def and def.types and def.types[1]
      end
    end

    -- A species with no definition sorts to the end. Ties keep their order.
    local function sortBox(key)
      local set = boxList(game)
      local n = #set
      local order = {}
      for i = 1, n do order[i] = i end
      table.sort(order, function(ia, ib)
        local ma, mb = set[ia], set[ib]
        local ka, kb = sortKey(ma, key), sortKey(mb, key)
        if ka == kb then
          -- BY TYPE falls back to dex, then to the current index
          if key == "type" then
            local da, db = sortKey(ma, "dex"), sortKey(mb, "dex")
            if da ~= db then
              if da == nil then return false end
              if db == nil then return true end
              return da < db
            end
          end
          return ia < ib
        end
        if ka == nil then return false end
        if kb == nil then return true end
        -- strongest first
        if key == "level" then return ka > kb end
        return ka < kb
      end)
      local sorted = {}
      for i, oldIndex in ipairs(order) do sorted[i] = set[oldIndex] end
      for i = 1, n do set[i] = sorted[i] end
    end

    -- By table identity, in any order, so UNDO can never resurrect a mon that
    -- was moved away or drop one that arrived.
    local function samePokemon(a, b)
      if #a ~= #b then return false end
      local counts = {}
      for _, mon in ipairs(a) do counts[mon] = (counts[mon] or 0) + 1 end
      for _, mon in ipairs(b) do
        if not counts[mon] or counts[mon] == 0 then return false end
        counts[mon] = counts[mon] - 1
      end
      return true
    end

    local function snapshotForUndo()
      local set = boxList(game)
      local copy = {}
      for i, mon in ipairs(set) do copy[i] = mon end
      self.sortUndo = { boxNum = game.save.currentBox, mons = copy }
    end

    -- Refuses unless the snapshot still describes what is in the box.
    local function undoSort()
      local snap = self.sortUndo
      if not snap or snap.boxNum ~= game.save.currentBox then return false end
      local set = boxList(game)
      if not samePokemon(snap.mons, set) then return false end
      for i, mon in ipairs(snap.mons) do set[i] = mon end
      return true
    end

    -- ------- FIND and FIND NEXT
    --
    -- Every box as one ring of slots, walked forward from the cursor. The party
    -- is not searched.
    local function slotAt(g)
      local boxNum = math.floor((g - 1) / Boxes.CAPACITY) + 1
      local idx = ((g - 1) % Boxes.CAPACITY) + 1
      return boxNum, idx
    end
    local function slotOf(boxNum, idx) return (boxNum - 1) * Boxes.CAPACITY + idx end

    local function matchesQuery(mon, query)
      -- By its species an egg must not match (#8); by name it still does.
      if mon.isEgg then
        if query.kind ~= "species" then return false end
        return (mon.nickname or "EGG"):lower():find(query.value:lower(), 1, true) ~= nil
      end
      if query.kind == "species" then
        local q = query.value:lower()
        local def = defOf(game, mon)
        local nick = (mon.nickname or ""):lower()
        local name = (def and def.name or ""):lower()
        local id = tostring(mon.species or ""):lower()
        return nick:find(q, 1, true) ~= nil
          or name:find(q, 1, true) ~= nil
          or id:find(q, 1, true) ~= nil
      elseif query.kind == "type" then
        local def = defOf(game, mon)
        if not (def and def.types) then return false end
        for _, t in ipairs(def.types) do
          if t == query.value then return true end
        end
        return false
      elseif query.kind == "mark" then
        return getMark(mon, query.value)
      end
      return false
    end

    -- The cursor's own cell is checked last, so a lone match under it is found.
    local function findNext(query)
      local boxes = Boxes.ensure(game.save)
      local total = Boxes.COUNT * Boxes.CAPACITY
      local start = slotOf(game.save.currentBox, index())
      self.header = false
      for step = 1, total do
        local g = ((start - 1 + step) % total) + 1
        local boxNum, idx = slotAt(g)
        local mon = boxes[boxNum][idx]
        if mon and matchesQuery(mon, query) then
          focusBox(boxNum)
          self.col = (idx - 1) % COLS
          self.row = math.floor((idx - 1) / COLS)
          self.header = false
          say(Strings("FOUND %s!", nameOf(game, mon)))
          return true
        end
      end
      say(Strings("NOT FOUND."))
      return false
    end

    local function runFind(query, menus)
      self.findQuery = query
      findNext(query)
      for _, menu in ipairs(menus) do menu:close() end
    end

    -- from the data, so a mod's own types show up too
    local function allTypes()
      local seen, out = {}, {}
      for _, def in pairs(game.data.pokemon or {}) do
        if def.types then
          for _, t in ipairs(def.types) do
            if not seen[t] then
              seen[t] = true
              out[#out + 1] = t
            end
          end
        end
      end
      table.sort(out)
      return out
    end

    local function openFindType(findMenu, boxMenu)
      local items = {}
      for _, t in ipairs(allTypes()) do
        table.insert(items, { label = t, value = t })
      end
      local sub
      sub = mod.ui.ListMenu.new(game, Strings("TYPE"), items, {
        kind = "gen3_box_find_type",
        onChoose = function(item)
          runFind({ kind = "type", value = item.value }, { sub, findMenu, boxMenu })
        end,
      })
      game.stack:push(sub)
    end

    local function openFindMark(findMenu, boxMenu)
      local items = {}
      for _, name in ipairs(MARK_ORDER) do
        table.insert(items, { label = Strings(name), value = name })
      end
      local sub
      sub = mod.ui.ListMenu.new(game, Strings("MARK"), items, {
        kind = "gen3_box_find_mark",
        onChoose = function(item)
          runFind({ kind = "mark", value = item.value }, { sub, findMenu, boxMenu })
        end,
      })
      game.stack:push(sub)
    end

    -- An empty confirm is NamingScreen's "declined" and starts no search.
    local function openFindSpecies(findMenu, boxMenu)
      game.stack:push(mod.ui.NamingScreen.new(game, {
        title = Strings("FIND SPECIES"),
        maxLen = 10,
        default = "",
        onDone = function(name)
          if name == "" then
            findMenu:close()
            boxMenu:close()
            return
          end
          runFind({ kind = "species", value = name }, { findMenu, boxMenu })
        end,
      }))
    end

    local function openFindMenu(boxMenu)
      local items = {
        { label = Strings("SPECIES"), value = "species" },
        { label = Strings("TYPE"), value = "type" },
        { label = Strings("MARK"), value = "mark" },
      }
      local sub
      sub = mod.ui.ListMenu.new(game, Strings("FIND"), items, {
        kind = "gen3_box_find",
        onChoose = function(item)
          if item.value == "species" then
            openFindSpecies(sub, boxMenu)
          elseif item.value == "type" then
            openFindType(sub, boxMenu)
          elseif item.value == "mark" then
            openFindMark(sub, boxMenu)
          end
        end,
      })
      game.stack:push(sub)
    end

    -- ------- MARK MODE and the marking window
    --
    -- Tile-aligned in BIG, so its palette zone lands on the pixels it draws.
    local function markWindowRect()
      local L = layout(game)
      local k = L.cell / 28
      return 8 * k, 48 * k, 144 * k, 48 * k
    end

    local function openMarkWindowOnCursor()
      local mon = list()[index()]
      if not mon then return end
      self.markWindow = { mon = mon, cursor = 1 }
    end

    -- The list is vertical; left and right are kept for old habits.
    local function updateMarkWindow()
      local input = game.input
      local win = self.markWindow
      if input:wasPressed("left") or input:wasPressed("up") then
        win.cursor = win.cursor > 1 and win.cursor - 1 or #MARK_ORDER
      elseif input:wasPressed("right") or input:wasPressed("down") then
        win.cursor = win.cursor < #MARK_ORDER and win.cursor + 1 or 1
      elseif input:wasPressed("a") then
        local name = MARK_ORDER[win.cursor]
        setMark(win.mon, name, not getMark(win.mon, name))
      elseif input:wasPressed("b") then
        self.markWindow = nil
      end
    end

    -- ------- the BOX MENU
    local function boxMenuItems()
      local items = {}
      table.insert(items, { label = Strings("FIND"), value = "find" })
      if self.findQuery then
        table.insert(items, { label = Strings("FIND NEXT"), value = "findnext" })
      end
      table.insert(items, { label = Strings("SORT"), value = "sort" })
      table.insert(items, { label = Strings("JUMP TO BOX"), value = "jump" })
      table.insert(items, { label = Strings("NAME BOX"), value = "namebox" })
      table.insert(items, { label = Strings("WALLPAPER"), value = "wallpaper" })
      table.insert(items, { label = Strings("MARK MODE"), value = "markmode" })
      table.insert(items, { label = Strings("MOVE MANY"), value = "movemany" })
      table.insert(items, { label = Strings("WHAT'S NEW"), value = "news" })
      table.insert(items, { label = Strings("CANCEL"), value = "cancel" })
      return items
    end

    local function openSortMenu(parent)
      local items = {
        { label = Strings("BY DEX"), value = "dex" },
        { label = Strings("BY LEVEL"), value = "level" },
        { label = Strings("BY NAME"), value = "name" },
        { label = Strings("BY TYPE"), value = "type" },
        { label = Strings("UNDO"), value = "undo" },
      }
      local sub
      sub = mod.ui.ListMenu.new(game, Strings("SORT"), items, {
        kind = "gen3_box_sort",
        onChoose = function(item)
          if item.value == "undo" then
            if undoSort() then
              self.header = false
              say(Strings("UNDONE."))
              sub:close()
              parent:close()
            else
              -- refuses, changing nothing, and stays open
              sub.footer = Strings("CAN'T UNDO NOW.")
            end
            return
          end
          snapshotForUndo()
          sortBox(item.value)
          self.header = false
          say(Strings("SORTED."))
          sub:close()
          parent:close()
        end,
      })
      game.stack:push(sub)
    end

    local function openJumpMenu(parent)
      local boxes = Boxes.ensure(game.save)
      local items = {}
      for i = 1, Boxes.COUNT do
        local mark = i == game.save.currentBox and "*" or ""
        table.insert(items, {
          label = mark .. boxName(i),
          right = ("%d/%d"):format(#boxes[i], Boxes.CAPACITY),
          value = i,
        })
      end
      local sub
      sub = mod.ui.ListMenu.new(game, Strings("JUMP TO BOX"), items, {
        kind = "gen3_box_jump",
        onChoose = function(item)
          focusBox(item.value)
          self.header = false
          sub:close()
          parent:close()
        end,
      })
      game.stack:push(sub)
    end

    -- An empty confirm hands back `default`, the current name. Typing the plain
    -- "BOX n" clears a custom one.
    local function openNameBoxScreen(boxMenu)
      local n = game.save.currentBox
      game.stack:push(mod.ui.NamingScreen.new(game, {
        title = Strings("BOX NAME?"),
        maxLen = 8,
        default = boxName(n),
        onDone = function(name)
          local canonical = Strings("BOX %d", n)
          if name == "" or name == canonical then
            local names = mod.save:get("boxNames")
            if names then
              names[n] = nil
              names[tostring(n)] = nil
            end
          else
            local names = mod.save:get("boxNames")
            if not names then
              names = {}
              mod.save:set("boxNames", names)
            end
            names[n] = name
            names[tostring(n)] = nil
          end
          self.header = false
          boxMenu:close()
        end,
      }))
    end

    -- The chooser is drawn by this screen rather than pushed as a menu, so the
    -- box itself is the preview. Up and down change the scene, left and right
    -- the artist.
    local function openWallpaperMenu(parent)
      local n = game.save.currentBox
      local current = paperEntry(n)
      local cat = 1
      for i, w in ipairs(WALLPAPERS) do
        if w.id == current.id then cat = i end
      end
      -- remembered per scene, so moving up and down keeps the artist picked
      local art = {}
      for _, w in ipairs(WALLPAPERS) do art[w.id] = 1 end
      art[current.id] = current.art
      self.paperPick = { cat = cat, art = art[WALLPAPERS[cat].id],
                         artBy = art, box = n, id = WALLPAPERS[cat].id }
      self.header = false
      if parent then parent:close() end
    end

    local function openBoxMenu()
      local menu
      menu = mod.ui.ListMenu.new(game, boxName(game.save.currentBox),
        boxMenuItems(), {
        kind = "gen3_box_menu",
        onChoose = function(item)
          if item.value == "find" then
            openFindMenu(menu)
          elseif item.value == "findnext" then
            if self.findQuery then findNext(self.findQuery) end
            self.header = false
            menu:close()
          elseif item.value == "sort" then
            openSortMenu(menu)
          elseif item.value == "jump" then
            openJumpMenu(menu)
          elseif item.value == "namebox" then
            openNameBoxScreen(menu)
          elseif item.value == "wallpaper" then
            openWallpaperMenu(menu)
          elseif item.value == "markmode" then
            self.markMode = not self.markMode
            self.header = false
            menu:close()
          elseif item.value == "movemany" then
            -- A ticks, START moves, B leaves. Ticks belong to the box they were made
            -- in, because slot numbers mean nothing in another.
            self.moveMany = not self.moveMany
            self.many = {}
            self.manyBox = self.moveMany and game.save.currentBox or nil
            self.header = false
            say(self.moveMany
              and Strings("A:TICK START:MOVE")
              or Strings("MOVE MANY OFF."))
            menu:close()
          elseif item.value == "news" then
            self.openNews()
            self.header = false
            menu:close()
          elseif item.value == "cancel" then
            menu:close()
          end
        end,
      })
      game.stack:push(menu)
    end

    local function updateHeader()
      local input = game.input
      local L = layout(game)
      if input:wasPressed("down") then
        self.header = false
      elseif input:wasPressed("left") then
        -- In full screen the name row steps between panels.
        if L.full then movePanel(-1, 0) else changeBox(-1) end
      elseif input:wasPressed("right") then
        if L.full then movePanel(1, 0) else changeBox(1) end
      elseif input:wasPressed("up") then
        if L.full then
          -- up from a name goes to the bottom row of the panel above
          movePanel(0, -1)
          self.header = false
          self.row = rows() - 1
        elseif mod.options:get("wrap") then
          -- UP from the top row stopped here; UP again is what wraps.
          self.header = false
          self.row = rows() - 1
        end
      elseif input:wasPressed("a") then
        openBoxMenu()
      elseif input:wasPressed("start") then
        -- no summary to show here, so START is FIND NEXT
        if self.findQuery then findNext(self.findQuery) end
      elseif input:wasPressed("select") then
        switchMode()
      elseif input:wasPressed("b") then
        back()
      end
    end

    function self:update()
      -- The wallpaper clock: one tick per logic step, since draw can run more
      -- or less than once a frame. Before the early returns, so the box keeps
      -- moving behind an open popup.
      self.paperTick = (self.paperTick or 0) + 1

      if self.news then
        self.updateNews()
        return
      end

      if self.paperPick then
        local input = game.input
        local pick = self.paperPick
        local function styles() return artFor(WALLPAPERS[pick.cat].id) end
        if input:wasPressed("up") or input:wasPressed("down") then
          local step = input:wasPressed("up") and -1 or 1
          pick.moved = true
          pick.cat = ((pick.cat - 1 + step) % #WALLPAPERS) + 1
          pick.id = WALLPAPERS[pick.cat].id
          pick.art = pick.artBy[pick.id] or 1
        elseif input:wasPressed("left") or input:wasPressed("right") then
          local step = input:wasPressed("left") and -1 or 1
          pick.moved = true
          local list = styles()
          pick.art = ((pick.art - 1 + step) % #list) + 1
          pick.artBy[pick.id] = pick.art
        elseif input:wasPressed("select") then
          -- SELECT marks a favourite for the mod, not for this box.
          if pick.id == "FAVE" then
            say(Strings("PICK A REAL ONE."))
          else
            local added = toggleFave(pick.id, pick.art)
            say(Strings(added and "ADDED TO FAVOURITES." or "REMOVED."))
          end
        elseif input:wasPressed("start") then
          pick.moved = true
          -- RANDOM draws the scene and the artist together
          pick.cat = math.random(#WALLPAPERS)
          pick.id = WALLPAPERS[pick.cat].id
          local list = artFor(pick.id)
          pick.art = math.random(#list)
          pick.artBy[pick.id] = pick.art
        elseif input:wasPressed("a") then
          setPaperEntry(pick.box, pick.id, pick.art)
          self.paperPick = nil
          say(Strings("WALLPAPER SET."))
        elseif input:wasPressed("b") then
          self.paperPick = nil
        end
        return
      end

      if self.markWindow then
        updateMarkWindow()
        return
      end
      if self.mode == "box" and self.header then
        updateHeader()
        return
      end
      local input = game.input
      if input:wasPressed("up") then
        -- In full screen every panel's name leads to its own BOX MENU.
        if self.mode == "box" and self.row == 0 then
          self.header = true
        else
          move(0, -1)
        end
      elseif input:wasPressed("down") then move(0, 1)
      elseif input:wasPressed("left") then move(-1, 0)
      elseif input:wasPressed("right") then move(1, 0)
      elseif input:wasPressed("a") then
        if self.moveMany and self.mode == "box" then
          local set, i = list(), index()
          if game.save.currentBox ~= self.manyBox then
            say(Strings("TICKS BELONG TO BOX %d.", self.manyBox or 0))
          elseif not set[i] then
            say(Strings("NOTHING THERE."))
          else
            self.many[i] = (not self.many[i]) or nil
            local n = 0
            for _ in pairs(self.many) do n = n + 1 end
            say(Strings("%d TICKED. START:MOVE", n))
          end
        elseif self.held then
          place()
        elseif self.markMode then
          openMarkWindowOnCursor()
        else
          grab()
        end
      elseif input:wasPressed("select") then switchMode()
      elseif input:wasPressed("start") then
        if self.moveMany and self.mode == "box" then
          moveTicked()
        else
          showStats()
        end
      elseif input:wasPressed("b") then
        back()
      end
    end

    -- ------- drawing

    local function cellRect(i0, mode, panel)
      local L = layout(game)
      mode = mode or self.mode
      local n = mode == "box" and COLS or PARTY_COLS
      local c, r = i0 % n, math.floor(i0 / n)
      if mode ~= "box" then
        return L.partyX + c * L.cell, L.partyY + r * L.cell
      end
      if L.full then
        local ox, oy = panelOrigin(L, panel or self.panel or 0)
        return ox + c * L.cell, oy + 14 + r * L.cell
      end
      return L.gridX + c * L.cell, L.gridY + r * L.cell
    end
    self.cellRect = cellRect

    -- cellRect read backwards. Full screen answers the panel too, because there
    -- the same cell index exists once per box.
    local function hitAt(px, py)
      local L = layout(game)
      if not L or not L.cell or L.cell <= 0 then return nil end
      if self.mode == "box" and L.full then
        for p = 0, panelsShown(L) - 1 do
          local ox, oy = panelOrigin(L, p)
          local c = math.floor((px - ox) / L.cell)
          local r = math.floor((py - (oy + 14)) / L.cell)
          if c >= 0 and r >= 0 and c < COLS and r < ROWS then
            return r * COLS + c, p
          end
        end
        return nil
      end
      local n = self.mode == "box" and COLS or PARTY_COLS
      local rows = self.mode == "box" and ROWS or PARTY_ROWS
      local bx = self.mode == "box" and L.gridX or L.partyX
      local by = self.mode == "box" and L.gridY or L.partyY
      local c = math.floor((px - bx) / L.cell)
      local r = math.floor((py - by) / L.cell)
      if c < 0 or r < 0 or c >= n or r >= rows then return nil end
      return r * n + c, nil
    end
    self.hitAt = hitAt

    -- Both answer true when they did something, so the hook knows whether to
    -- consume the event.
    self.touchTap = function(i0, panel)
      if self.news or self.paperPick or self.markWindow then return false end
      local n = self.mode == "box" and COLS or PARTY_COLS
      local c, r = i0 % n, math.floor(i0 / n)
      local samePanel = (panel == nil) or (panel == (self.panel or 0))
      if not samePanel or c ~= self.col or r ~= self.row then
        if panel ~= nil and panel ~= (self.panel or 0) then
          self.panel = panel
          local L = layout(game)
          if L.full and panelBox then
            local b = panelBox(panel)
            if b then game.save.currentBox = b end
          end
        end
        self.col, self.row = c, r
        self.header = false
        return true
      end
      -- A second tap on the cell under the cursor is A, queued as a real press
      -- because what A does depends on the mode.
      pcall(function() mod.input:tap(game, "a") end)
      return true
    end
    -- A sprite mod can answer any size, so it is never assumed. Whole factors
    -- both ways: two-bit pixel art smears at 0.6.
    local function scaleFor(w, h, cell)
      local m = math.max(w, h)
      if m <= 0 then return 1 end
      if m <= cell then return math.max(1, math.floor(cell / m)) end
      return 1 / math.ceil(m / cell)
    end

    local function picScale(img, cell)
      return scaleFor(img:getWidth(), img:getHeight(), cell)
    end

    self.picScale = picScale

    self.layout = function() return layout(game) end

    self.paperIdOf = paperIdOf

    -- ------- overworld sprites from Wilds of Kanto
    --
    -- A whole 16-pixel sprite beats a halved battle pic in a CLASSIC cell. The
    -- other mod (github.com/YoDrehDenSwagAuf/overworld-spawn-mod) is asked at
    -- runtime for an image; nothing of its art is copied here, and every call
    -- into it is pcalled. Its def follows SpriteRenderer's contract: one image,
    -- frames stacked vertically, frame 0 facing down.
    local OW_MOD_ID = "overworld_wild_spawns"
    local OW_BLACK_PROVIDER_ID = "black" -- SpriteProviders.ID.BLACK

    -- Keyed by the mon, not its species: a shiny and a normal one differ
    -- (issue #2).
    local function owSpriteFor(mon)
      local cache = self.owSpriteCache
      local key = mon
      local cached = cache[key]
      if cached ~= nil then return cached or nil end

      local function miss()
        cache[key] = false
        return nil
      end

      local ok, handle = pcall(mod.find, OW_MOD_ID)
      if not ok or not handle or not handle.exports then return miss() end
      local ex = handle.exports

      -- The resolver that mod uses for its own party-menu icons, so the one
      -- known to work. It takes the mon, for form and shininess.
      local function viaPartyIcon()
        local service = ex.follower and ex.follower.spriteService
        if not service or type(service.resolvePartyIconDef) ~= "function" then
          return nil
        end
        local okDef, def = pcall(function()
          return service:resolvePartyIconDef(mon, game)
        end)
        if not okDef or type(def) ~= "table" or not def.image then return nil end
        return def, service
      end

      -- The documented general seam. A nil style is the player's own Sprite
      -- Style setting. Its black silhouette means every provider failed.
      local function viaProviders()
        local providers = ex.spriteProviders
        if not providers or type(providers.resolve) ~= "function" then
          return nil
        end
        local okResolve, result = pcall(function()
          return providers:resolve(nil, mon.species, nil, game)
        end)
        if not okResolve or type(result) ~= "table" or not result.def
            or result.error or result.providerId == OW_BLACK_PROVIDER_ID then
          return nil
        end
        if not result.def.image then return nil end
        return result.def
      end

      local def, service = viaPartyIcon()
      if not def then def = viaProviders() end
      if not def then return miss() end

      -- The service's loader knows that mod's true-colour handling.
      local img
      if service and type(service.getPartyIconImage) == "function" then
        local okOwn, own = pcall(function()
          return service:getPartyIconImage(def.image)
        end)
        if okOwn then img = own end
      end
      if not img then
        local okImg, loaded = pcall(Assets.image, def.image)
        if okImg then img = loaded end
      end
      if not img then return miss() end
      local okDim, iw, ih = pcall(function() return img:getWidth(), img:getHeight() end)
      if not okDim or not iw or not ih or iw <= 0 or ih <= 0 then return miss() end

      local frames = def.frames
      if type(frames) ~= "number" or frames < 1 then frames = 1 end
      local fh = ih / frames
      local okQuad, quad = pcall(love.graphics.newQuad, 0, 0, iw, fh, iw, ih)
      if not okQuad or not quad then return miss() end

      -- in that mod an unset trueColor means full colour
      local sprite = { image = img, quad = quad, w = iw, h = fh,
                       trueColor = def.trueColor ~= false }
      cache[key] = sprite
      return sprite
    end

    local function spriteToDraw(mon)
      -- that mod resolves by species and would draw the hatchling (#8)
      if owSpritesOn() and not mon.isEgg
          and layout(game).cell == LAYOUT.classic.cell then
        local sprite = owSpriteFor(mon)
        if sprite then
          return { kind = "ow", sprite = sprite, trueColor = sprite.trueColor }
        end
      end
      local img, trueColor, path, quad = picOf(game, mon)
      if img and quad then
        return { kind = "battle", img = img, quad = quad, trueColor = false }
      end
      if img then
        -- CLASSIC draws a battle pic halved, too small to animate
        if layout(game).cell > LAYOUT.classic.cell then
          img = animFrameFor(path, img, self.paperTick)
        end
        return { kind = "battle", img = img, trueColor = trueColor }
      end
      return nil
    end
    self.spriteToDraw = spriteToDraw

    -- ------- full-colour art and the shade remap (issue #4)
    --
    -- Under a palette zone the shader reads pixels as four DMG greys, which
    -- ruins art that is already coloured. A rect reported here is re-blitted
    -- unshaded. `false` remembers that this engine has no markTrueColor.
    local paletteFX
    local function markTrueColor(x, y, w, h)
      if w <= 0 or h <= 0 then return end
      if paletteFX == nil then
        local okFX, fx = pcall(require, "src.render.PaletteFX")
        paletteFX = okFX and type(fx) == "table"
          and type(fx.markTrueColor) == "function" and fx or false
      end
      if not paletteFX then return end
      pcall(paletteFX.markTrueColor, x, y, w, h)
    end

    -- True when nothing will colour the cells by zone, so the picture has to
    -- carry its own colours: always on Gold, which has no palette pass, and on
    -- Gen 1 whenever sgbPalettes opts the surface out of the remap.
    local function remapOff()
      if isGen2(game) then return true end
      local L = layout(game)
      if L.cell % 8 ~= 0 or L.gridX % 8 ~= 0 or L.gridY % 8 ~= 0
         or L.partyX % 8 ~= 0 or L.partyY % 8 ~= 0 then
        return false
      end
      if self.mode ~= "box" and not L.full then return false end
      local paper = paperOf(game.save.currentBox)
      if self.mode == "box" and self.paperPick then
        paper = paperOf(self.paperPick.box, self.paperPick)
      end
      if not (paper and paper.palette) then return false end
      local okFX, FX = pcall(require, "src.render.PaletteFX")
      return okFX and type(FX.trueColorZone) == "function" or false
    end
    self.remapOff = remapOff

    -- The species' four colours. Gen 1's PaletteFX.monPal answers nil on Gold,
    -- which keeps its own table and gives a shiny its own pair.
    local function monColours(species, mon)
      if isGen2(game) then
        local okP, P = pcall(require, "src.world.gen2.Palettes")
        if not (okP and type(P) == "table"
                and type(P.monColors) == "function") then
          return nil
        end
        local shiny = false
        if mon and mon.dvs then
          local okS, Stats = pcall(require, "src.pokemon.Stats")
          if okS and type(Stats.isShiny) == "function" then
            local ok, v = pcall(Stats.isShiny, mon.dvs)
            shiny = ok and v or false
          end
        end
        local ok, colours =
          pcall(P.monColors, game.data and game.data.gen2Palettes,
                species, shiny)
        return ok and colours or nil
      end
      local okFX, FX = pcall(require, "src.render.PaletteFX")
      if not okFX then return nil end
      return FX.monPal(game.data, species)
    end

    local function paintPic(img, dx, dy, k, species, mon, quad)
      local g = love.graphics
      local sh = nil
      local okFX, FX = pcall(require, "src.render.PaletteFX")
      if okFX and species and type(FX.shader) == "function" then
        local colors = monColours(species, mon)
        local ok, made = pcall(FX.shader)
        if colors and ok and made then
          local sent = pcall(FX.sendColors, made, colors)
          if sent and pcall(g.setShader, made) then sh = made end
        end
      end
      if quad then
        pcall(g.draw, img, quad, dx, dy, 0, k, k)
      else
        pcall(g.draw, img, dx, dy, 0, k, k)
      end
      if sh then pcall(g.setShader) end
    end

    -- ------- Crystal's own animation
    --
    -- The engine extracts `anim` with a `sheet` and a `count`: a column of whole
    -- pictures, the base one on top. Each Unown letter carries its own.
    local animSheets = {}
    local function animMode()
      local ok, v = pcall(function() return mod.options:get("anim") end)
      return (ok and v) or "all"
    end

    -- by identity: the grid is drawn from the save's own tables
    local function cursorMon()
      if self.held and self.held.mon then return self.held.mon end
      local ok, set = pcall(list)
      if not ok or type(set) ~= "table" then return nil end
      local okI, i = pcall(index)
      if not okI then return nil end
      return set[i]
    end

    local function crystalAnim(def, mon)
      if not def then return nil end
      local mode = animMode()
      if mode == "off" then return nil end
      if mode == "one" and mon ~= cursorMon() then return nil end
      local rec = def.anim
      local okU, Unown = pcall(require, "src.core.gen2.Unown")
      if okU and type(Unown) == "table" and def.id == Unown.SPECIES then
        local letter = mon and Unown.monLetter(mon)
        local named = letter and Unown.name(Unown.index(letter))
        local form = named and def.letters and def.letters[named]
        rec = (form and form.anim) or rec
      end
      if not (rec and rec.sheet and rec.count and rec.count > 0) then
        return nil
      end
      local hit = animSheets[rec.sheet]
      if hit == nil then
        local ok, img = pcall(Assets.image, rec.sheet)
        hit = (ok and img) or false
        animSheets[rec.sheet] = hit
      end
      if not hit then return nil end
      local size = hit:getWidth()
      local total = rec.count + 1          -- the base picture, then the frames
      -- a flat rate; the per-frame durations are not read
      local at = math.floor((self.paperTick or 0) / 10) % total
      local okQ, quad = pcall(love.graphics.newQuad, 0, at * size,
        size, size, hit:getWidth(), hit:getHeight())
      if not okQ or not quad then return nil end
      return hit, quad, size
    end

    local function drawPic(mon, x, y)
      local L = layout(game)
      local chosen = spriteToDraw(mon)
      if not chosen then return end
      if chosen.kind == "ow" then
        local sprite = chosen.sprite
        local k = scaleFor(sprite.w, sprite.h, L.cell)
        local w, h = sprite.w * k, sprite.h * k
        local dx, dy = x + (L.cell - w) / 2, y + (L.cell - h) / 2
        love.graphics.draw(sprite.image, sprite.quad, dx, dy, 0, k, k)
        if chosen.trueColor then markTrueColor(dx, dy, w, h) end
        return
      end
      local img = chosen.img
      local quad, qsize = nil, nil
      if chosen.quad then
        -- ICON_EGG's first frame is as wide as its sheet
        quad, qsize = chosen.quad, img:getWidth()
      end
      -- CLASSIC is too small for it, and an egg's `anim` is the hatchling's
      if not quad and not mon.isEgg and not chosen.trueColor
          and L.cell > LAYOUT.classic.cell then
        local sheet, q, size = crystalAnim(defOf(game, mon), mon)
        if sheet then img, quad, qsize = sheet, q, size end
      end
      local k = quad and scaleFor(qsize, qsize, L.cell) or picScale(img, L.cell)
      local w = (quad and qsize or img:getWidth()) * k
      local h = (quad and qsize or img:getHeight()) * k
      local dx, dy = x + (L.cell - w) / 2, y + (L.cell - h) / 2
      local remap = self.remapNow
      if remap == nil then remap = remapOff() end
      -- the egg wears Gold's own EGG palette row, not the hatchling's
      local species = (not chosen.trueColor) and remap
        and (mon.isEgg and "EGG" or mon.species) or nil
      paintPic(img, dx, dy, k, species, mon, quad)
      if chosen.trueColor then markTrueColor(dx, dy, w, h) end
    end

    -- Vector shapes on a white pad: the font has no glyph for them.
    local function drawShape(name, cx, cy, size)
      if name == "CIRCLE" then
        love.graphics.circle("fill", cx, cy, size / 2)
      elseif name == "SQUARE" then
        love.graphics.rectangle("fill", cx - size / 2, cy - size / 2, size, size)
      elseif name == "TRIANGLE" then
        poly("fill", cx, cy - size / 2,
          cx - size / 2, cy + size / 2, cx + size / 2, cy + size / 2)
      elseif name == "HEART" then
        local r = size / 4
        love.graphics.circle("fill", cx - r, cy - r, r)
        love.graphics.circle("fill", cx + r, cy - r, r)
        poly("fill", cx - size / 2, cy - r,
          cx + size / 2, cy - r, cx, cy + size / 2)
      end
    end

    local function drawMarks(mon, x, y)
      if not anyMarks(mon) then return end
      local cell = layout(game).cell
      local k = cell / 28
      local size = 4 * k
      local gap = 1 * k
      local n = #MARK_ORDER
      local totalW = n * size + (n - 1) * gap
      local totalH = size
      local px = x + gap
      local py = y + cell - totalH - gap
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", px - gap, py - gap,
        totalW + 2 * gap, totalH + 2 * gap)
      love.graphics.setColor(0, 0, 0, 1)
      for i, name in ipairs(MARK_ORDER) do
        if getMark(mon, name) then
          local cx = px + (i - 1) * (size + gap) + size / 2
          drawShape(name, cx, py + size / 2, size)
        end
      end
    end

    -- ------- a palette per Pokemon
    --
    -- Gen 1 only. One zone per occupied cell, each the species' own palette; a
    -- 28-pixel cell is not whole tiles and gets none. Never called on Gold.
    function self:sgbPalettes(game)
      local L = layout(game)
      -- A stray offset would slide every palette off its sprite.
      if L.cell % 8 ~= 0 or L.gridX % 8 ~= 0 or L.gridY % 8 ~= 0
         or L.partyX % 8 ~= 0 or L.partyY % 8 ~= 0 then
        return nil
      end
      local PaletteFX = require("src.render.PaletteFX")
      local tiles = L.cell / 8

      -- The base zone comes first and covers the whole surface: what no zone
      -- covers composites black. PaletteFX.whole() is fixed at 160x144.
      local paper = (self.mode == "box" or L.full)
        and paperOf(game.save.currentBox) or nil
      if self.mode == "box" and self.paperPick then
        paper = paperOf(self.paperPick.box, self.paperPick)
      end

      -- A wallpaper is already coloured, and remapping it would flatten it onto
      -- four tones, so a surface with painted art anywhere on it opts out. In full
      -- screen that means any panel, not only the cursor's.
      local painted = paper and paper.palette
      if not painted and L.full and self.mode == "box" then
        for p = 0, panelsShown(L) - 1 do
          local pp = paperOf(panelBox(p))
          if pp and pp.palette then painted = pp.palette; break end
        end
      end
      local bare = painted
        and type(PaletteFX.trueColorZone) == "function"
        and PaletteFX.trueColorZone(0, 0, L.w / 8 - 1, L.h / 8 - 1)
      local zones = {
        bare or PaletteFX.zone((paper and paper.palette) or PaletteFX.GRAYS,
          0, 0, L.w / 8 - 1, L.h / 8 - 1),
      }

      -- On a scene there are no per-cell zones: a zone is a rectangle and would
      -- repaint the wallpaper around the sprite. paintPic colours the picture.
      --
      -- Every zone is a scissored blit of the whole canvas, hence the ceiling.
      local MAX_ZONES = 40
      local function add(set, mode, panel)
        for i, mon in ipairs(set) do
          if #zones >= MAX_ZONES then break end
          local colors = PaletteFX.monPal(game.data, mon.species)
          if colors then
            local x, y = cellRect(i - 1, mode, panel)
            local tx, ty = x / 8, y / 8
            zones[#zones + 1] =
              PaletteFX.zone(colors, tx, ty, tx + tiles - 1, ty + tiles - 1)
          end
        end
      end

      -- Only the pane on screen: the two overlap.
      if not bare then
        if self.mode == "box" then
          if L.full then
            for p = 0, (L.acrossN or 1) * (L.downN or 1) - 1 do
              add(game.save.boxes[panelBox(p)] or {}, "box", p)
            end
          else
            add(boxList(game), "box")
          end
        else
          add(game.save.party, "party")
        end
        -- the carried mon needs a zone of its own
        if self.held and self.held.mon then
          local colors = PaletteFX.monPal(game.data, self.held.mon.species)
          if colors then
            local x, y = cellRect(self.row * cols() + self.col)
            local tx, ty = x / 8, y / 8
            zones[#zones + 1] =
              PaletteFX.zone(colors, tx, ty, tx + tiles - 1, ty + tiles - 1)
          end
        end
      end
      -- last, so it draws in clean greys over any species' zone
      if self.markWindow then
        local x, y, w, h = markWindowRect()
        zones[#zones + 1] =
          PaletteFX.zone(PaletteFX.GRAYS, x / 8, y / 8, (x + w) / 8 - 1, (y + h) / 8 - 1)
      end

      if not zones[1] then return nil end
      return zones
    end

    local function outline(x, y, w, h)
      love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    end

    local TEXT_X = 4
    -- an 8-pixel glyph with a little air, for both bands
    local CAPTION_BAND = 14

    -- Black on solid bands; below SOLID, the ink captionInk chose.
    local inkColour = nil

    local function caption(text, x, y)
      if bandAlpha() and inkColour then
        local c = inkColour
        love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
        local advance = Font.draw(text, x, y)
        love.graphics.setColor(0, 0, 0, 1)
        return advance
      end
      return Font.draw(text, x, y)
    end
    local function textMax() return layout(game).w - TEXT_X * 2 end
    local function footerY() return layout(game).h - 12 end

    local function fitTo(text, maxW)
      text = tostring(text or "")
      while #text > 1 and Font.width(text) > maxW do
        text = text:sub(1, #text - 1)
      end
      return text
    end

    local function fit(text) return fitTo(text, textMax()) end

    -- ------- WHAT'S NEW
    --
    -- Opens by itself once per NEWS_VERSION, and from the BOX MENU. The contest
    -- comes first because it is what people stop reading before.
    local NEWS_VERSION = "1.26.0"

    -- { text, true } draws the line in the accent colour.
    local NEWS_ACCENT = { 32, 96, 208 }
    local NEWS = {
      {
        title = "THE CONTEST",
        lines = {
          { "Draw a box", true },
          { "wallpaper and", true },
          { "it ships with", true },
          { "your name on it.", true },
          { "" },
          { "The menu shows" },
          { "who drew each" },
          { "wallpaper, so" },
          { "your name is" },
          { "where it counts." },
        },
      },
      {
        title = "WHAT TO DRAW",
        lines = {
          { "144 pixels tall." },
          { "Any width, any" },
          { "colours." },
          { "" },
          { "Nobody has drawn" },
          { "SAKURA, STORM,", true },
          { "CIRCUIT, TRAIN", true },
          { "or 90S yet.", true },
        },
      },
      {
        title = "HOW TO ENTER",
        lines = {
          { "A pull request" },
          { "on GitHub:" },
          { "MadeinTaly/", true },
          { "gen1recomp-", true },
          { "gen3-boxes", true },
          { "" },
          { "CONTEST.md has" },
          { "the rest. CC0 or" },
          { "CC BY art, and" },
          { "no deadline." },
        },
      },
      {
        title = "TOUCH",
        lines = {
          { "Play it with", true },
          { "your fingers.", true },
          { "" },
          { "Tap a cell to" },
          { "point, tap it" },
          { "again to grab." },
          { "" },
          { "Drag: box to" },
          { "box. Pinch:" },
          { "cell size." },
        },
      },
      {
        title = "IT IS ON",
        lines = {
          { "Made for phones," },
          { "and on from the" },
          { "start." },
          { "" },
          { "To turn it off:" },
          { "START - MODS -", true },
          { "GEN 3 BOX -", true },
          { "OPTIONS - TOUCH", true },
        },
      },
      {
        title = "WALLPAPERS",
        lines = {
          { "98 wallpapers,", true },
          { "one per box.", true },
          { "" },
          { "Original scenes" },
          { "redrawn.", true },
          { "90S: MEMPHIS", true },
          { "and PRISM.", true },
          { "" },
          { "Next page: how" },
          { "to change one." },
        },
      },
      {
        title = "SET A WALLPAPER",
        lines = {
          { "UP on the box" },
          { "name opens the" },
          { "BOX MENU." },
          { "" },
          { "Pick WALLPAPER.", true },
          { "" },
          { "Up, down: place" },
          { "Left, right: who" },
          { "SELECT: a" },
          { "favourite" },
        },
      },
      {
        title = "FULL SCREEN",
        lines = {
          { "The box fills", true },
          { "your whole", true },
          { "device, several", true },
          { "boxes at once.", true },
          { "" },
          { "It is on from" },
          { "the start." },
          { "" },
          { "Next page: where" },
        },
      },
      {
        title = "WHERE IT IS",
        lines = {
          { "START - MODS -" },
          { "GEN 3 BOX -" },
          { "OPTIONS -" },
          { "FULL SCREEN.", true },
          { "" },
          { "GRID is there" },
          { "too: CLASSIC" },
          { "fits more boxes," },
          { "BIG draws them" },
          { "bigger." },
        },
      },
      {
        title = "IN THE BOX",
        lines = {
          { "PEEK: the boxes", true },
          { "either side show" },
          { "at the edges." },
          { "" },
          { "MOVE MANY, in", true },
          { "the BOX MENU:" },
          { "A ticks, START" },
          { "moves them all." },
        },
      },
    }

    local function newsSeen()
      local ok, value = pcall(function() return mod.save:get("newsSeen") end)
      return ok and value or nil
    end

    -- Older-than, not different-from: a save from a newer build must not be told
    -- about features this one does not have. No stamp is a first install.
    local function olderThan(seen, target)
      if seen == nil or seen == "" then return true end -- first install
      if seen == target then return false end
      local function parts(v)
        local out = {}
        -- a prerelease compares on its release numbers
        for n in tostring(v):gmatch("%d+") do out[#out + 1] = tonumber(n) end
        return out
      end
      local a, b = parts(seen), parts(target)
      for i = 1, math.max(#a, #b) do
        local x, y = a[i] or 0, b[i] or 0
        if x ~= y then return x < y end
      end
      return false
    end

    local function closeNews()
      self.news = nil
      pcall(function() mod.save:set("newsSeen", NEWS_VERSION) end)
    end
    self.closeNews = closeNews

    local function openNews()
      self.news = { page = 1 }
    end
    self.openNews = openNews
    self.newsPages = NEWS
    self.newsVersion = NEWS_VERSION

    -- armed here: inside draw it would run again every frame
    if olderThan(newsSeen(), NEWS_VERSION) then openNews() end
    self.newsOlderThan = olderThan

    -- Laid out in CLASSIC pixels and drawn at whole scale.
    local function newsScale(L)
      return math.max(1, math.floor(L.cell / 28))
    end
    local function newsRect(L)
      local k = newsScale(L)
      local w = math.min(L.w - 8, 152 * k)
      local h = math.min(L.h - 8, 136 * k)
      local x = math.floor((L.w - w) / 2)
      local y = math.floor((L.h - h) / 2)
      return x - x % 8, y - y % 8, w, h, k
    end
    self.newsRect = newsRect
    -- in font pixels: the panel less its margins, over its scale
    local function newsInner(L)
      local _, _, w, _, k = newsRect(L)
      return math.floor((w - 16 * k) / k)
    end
    self.newsInner = newsInner

    local function wrapTo(text, maxW)
      local out, line = {}, nil
      for word in tostring(text or ""):gmatch("%S+") do
        local try = line and (line .. " " .. word) or word
        if Font.width(try) <= maxW or not line then
          line = try
        else
          out[#out + 1] = line
          line = word
        end
      end
      out[#out + 1] = line or ""
      return out
    end
    self.wrapNews = wrapTo

    local function drawNews()
      local page = NEWS[self.news and self.news.page or 1]
      if not page then return end
      local L = layout(game)
      local x, y, w, h, k = newsRect(L)
      local g = love.graphics
      g.setColor(1, 1, 1, 1)
      g.rectangle("fill", x, y, w, h)
      g.setColor(0, 0, 0, 1)
      outline(x, y, w, h)
      outline(x + 2, y + 2, w - 4, h - 4)

      local inner = newsInner(L)
      local scaled = k > 1 and pcall(function()
        g.push()
        g.translate(x, y)
        g.scale(k, k)
      end)
      -- if the transform did not take, the page is drawn small
      local ox0, oy0 = x, y
      if scaled then ox0, oy0 = 0, 0 end
      local step = scaled and 1 or k
      local ty = oy0 + 8 * (scaled and 1 or k)
      local tx0 = ox0 + 8 * (scaled and 1 or k)
      local bottom = (scaled and (h / k) or h) + oy0
      g.setColor(0, 0, 0, 1)
      Font.draw(fitTo(Strings("%s %s", page.title, NEWS_VERSION), inner),
        tx0, ty)
      ty = ty + 14 * step
      for _, entry in ipairs(page.lines) do
        local text = type(entry) == "table" and entry[1] or entry
        local hi = type(entry) == "table" and entry[2]
        for _, line in ipairs(wrapTo(text, inner)) do
          if ty + 8 * step <= bottom - 14 * step then
            if hi then
              g.setColor(NEWS_ACCENT[1] / 255, NEWS_ACCENT[2] / 255,
                NEWS_ACCENT[3] / 255, 1)
            else
              g.setColor(0, 0, 0, 1)
            end
            Font.draw(line, tx0, ty)
            ty = ty + 10 * step
          end
        end
      end

      g.setColor(0, 0, 0, 1)
      local last = self.news.page >= #NEWS
      Font.draw(fitTo(Strings("%d/%d %s", self.news.page, #NEWS,
        last and "A:CLOSE" or "A:NEXT B:EXIT"), inner),
        tx0, bottom - 12 * step)
      if scaled then pcall(g.pop) end
      -- real colours, or the shade remap greys the accent
      markTrueColor(x, y, w, h)
      g.setColor(0, 0, 0, 1)
    end
    self.drawNews = drawNews

    local function updateNews()
      local input = game.input
      if input:wasPressed("b") then
        closeNews()
      elseif input:wasPressed("a") or input:wasPressed("right")
             or input:wasPressed("start") then
        if self.news.page >= #NEWS then
          closeNews()
        else
          self.news.page = self.news.page + 1
        end
      elseif input:wasPressed("left") then
        self.news.page = math.max(1, self.news.page - 1)
      end
    end
    self.updateNews = updateNews

    -- The chooser has no window, so nothing covers the wallpaper: the footer
    -- says the scene and the artist.
    local function paperPickLine()
      local pick = self.paperPick
      if not pick then return nil end
      -- Until the first move the footer says which keys work.
      if not pick.moved then
        return Strings("UP/DOWN SCENE"), Strings("L/R ARTIST")
      end
      local list = artFor(pick.id)
      local by = (list[math.max(1, math.min(#list, pick.art))] or list[1]).by
      if #list > 1 then by = "<" .. by .. ">" end
      -- the font has no star, so the mark is a word
      if faveIndexOf(pick.id, pick.art) then by = by .. " FAV" end
      return pick.id, by
    end

    -- Drawn by the box screen, not a ChoiceBox: that is not opaque, and under
    -- BIG it would drop the canvas to 160x144 with this screen still drawing.
    local function drawMarkWindow()
      local win = self.markWindow
      if not win then return end
      local x, y, w, h = markWindowRect()
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", x, y, w, h)
      love.graphics.setColor(0, 0, 0, 1)
      outline(x, y, w, h)
      -- the game's own arrow, or an outline on a boot without Theme
      local rowY = y + 4
      for i, name in ipairs(MARK_ORDER) do
        local text = fitTo((getMark(win.mon, name) and "*" or " ") .. Strings(name),
          w - 24)
        Font.draw(text, x + 16, rowY)
        if i == win.cursor then
          if Theme and Theme.cursor then
            Font.drawCode(Theme.cursor, x + 6, rowY)
          else
            outline(x + 4, rowY - 1, Font.width(text) + 14, 10)
          end
        end
        rowY = rowY + 10
      end
    end

    self.drawArt = drawArt
    self.reshade = reshade
    self.drawWallpaper = function(paper, w, h, style)
      return drawWallpaper(paper, w, h, style, self.paperTick)
    end

    -- A pale square over the scene, so a Pokemon sits on something light.
    local function drawCellWash(x, y, size)
      local alpha = slotAlpha()
      if alpha <= 0 then return end
      love.graphics.setColor(1, 1, 1, alpha)
      love.graphics.rectangle("fill", x, y, size, size)
      love.graphics.setColor(0, 0, 0, 1)
    end

    function self:draw()
      love.graphics.clear(1, 1, 1, 1)
      love.graphics.setColor(0, 0, 0, 1)
      -- once a frame, not once a cell
      self.remapNow = remapOff()

      local L = layout(game)
      if L.full and self.mode == "party" then
        -- the party pane wears the scene of the cursor's box
        local paper, style = paperOf(game.save.currentBox), artOf(game.save.currentBox)
        drawWallpaper(paper, L.w, L.h, style, self.paperTick)
        local band = bandAlpha()
        inkColour = captionInk(reshade(paper, style))
        if band ~= 0 then
          local tint = bandTint(reshade(paper, style))
          if tint then
            love.graphics.setColor(tint[1] / 255, tint[2] / 255, tint[3] / 255, band or 1)
          else
            love.graphics.setColor(1, 1, 1, band or 1)
          end
          love.graphics.rectangle("fill", 0, 0, L.w, CAPTION_BAND)
          love.graphics.rectangle("fill", 0, footerY() - 2, L.w, L.h - footerY() + 2)
        end
        love.graphics.setColor(0, 0, 0, 1)
      end
      if self.mode == "box" then
        -- while the chooser is open the box wears what it points at
        local paper, style
        if self.paperPick then
          paper = paperOf(self.paperPick.box, self.paperPick)
          style = artOf(self.paperPick.box, self.paperPick)
        else
          paper = paperOf(game.save.currentBox)
          style = artOf(game.save.currentBox)
        end
        if L.full then
          -- One scene per panel, the chooser's preview on the cursor's one. The
          -- surround stays white: a wallpaper belongs to one box.
          local PW, PH = L.panelW or PANEL_W, L.panelH or PANEL_H
          love.graphics.setColor(1, 1, 1, 1)
          love.graphics.rectangle("fill", 0, 0, L.w, L.h)
          for p = 0, panelsShown(L) - 1 do
            local ox, oy = panelOrigin(L, p)
            local boxNum = panelBox(p)
            local pPaper, pStyle
            if self.paperPick and p == (self.panel or 0) then
              pPaper = paper
              pStyle = style
            else
              pPaper, pStyle = paperOf(boxNum), artOf(boxNum)
            end
            local okDraw = pcall(function()
              love.graphics.push()
              love.graphics.translate(ox - 4, oy)
              -- drawWallpaper paints nothing on PLAIN, so white goes first
              love.graphics.setColor(1, 1, 1, 1)
              love.graphics.rectangle("fill", 0, 0, PW - 4, PH - 4)
              love.graphics.setColor(0, 0, 0, 1)
              drawWallpaper(pPaper, PW - 4, PH - 4, pStyle,
                self.paperTick)
              love.graphics.pop()
            end)
            if not okDraw then pcall(love.graphics.pop) end
          end

          -- PEEK: the next box in the strip left under the last panel
          if peekOn() then
            local shown = panelsShown(L)
            local nextBox = panelBox(shown)
            local lastX, lastY = panelOrigin(L, shown - 1)
            local restY = lastY + PH
            local restX = lastX + PW
            local room = L.h - restY - 12
            if room >= 20 then
              local okPeek = pcall(function()
                love.graphics.push()
                love.graphics.translate(L.gridX - 4, restY)
                drawWallpaper(paperOf(nextBox), PW - 4, room,
                  artOf(nextBox), self.paperTick)
                love.graphics.pop()
              end)
              if not okPeek then pcall(love.graphics.pop) end
              local cells = game.save.boxes[nextBox] or {}
              caption(fitTo(Strings("%s %d/%d", boxName(nextBox), #cells,
                Boxes.CAPACITY), PW - 8), L.gridX, restY)
              for c = 0, COLS - 1 do
                local x = L.gridX + c * L.cell
                local y = restY + 14
                if y + 8 < L.h - 12 then
                  drawCellWash(x, y, L.cell)
                  love.graphics.setColor(0, 0, 0, 0.25)
                  outline(x, y, L.cell, L.cell)
                  love.graphics.setColor(1, 1, 1, 1)
                  if cells[c + 1] then drawPic(cells[c + 1], x, y) end
                  love.graphics.setColor(0, 0, 0, 1)
                end
              end
            end
          end
        else
          drawWallpaper(paper, L.w, L.h, style, self.paperTick)
          -- PEEK: each neighbour's wallpaper and one column of its slots, in the
          -- margin the grid leaves
          if peekOn() and self.mode == "box" and not self.paperPick then
            local margin = L.gridX
            if margin >= 10 then
              for side = -1, 1, 2 do
                local n = ((game.save.currentBox - 1 + side) % Boxes.COUNT) + 1
                local ox = side < 0 and (margin - L.cell) or (L.w - margin)
                local okPeek = pcall(function()
                  love.graphics.push()
                  love.graphics.translate(ox, 0)
                  drawWallpaper(paperOf(n), L.cell, L.h, artOf(n), self.paperTick)
                  love.graphics.pop()
                end)
                if not okPeek then pcall(love.graphics.pop) end
                local cells = game.save.boxes[n] or {}
                for r = 0, ROWS - 1 do
                  local y = L.gridY + r * L.cell
                  drawCellWash(ox, y, L.cell)
                  love.graphics.setColor(0, 0, 0, 0.25)
                  outline(ox, y, L.cell, L.cell)
                  love.graphics.setColor(1, 1, 1, 1)
                  local mon = cells[r * COLS + (side < 0 and COLS or 1)]
                  if mon then drawPic(mon, ox, y) end
                  love.graphics.setColor(0, 0, 0, 1)
                end
              end
            end
          end
        end
        local band = bandAlpha()
        -- the palette the style draws with, not the scene's own
        local shown = reshade(paper, style)
        inkColour = captionInk(shown)
        if band ~= 0 then
          local tint = bandTint(shown)
          if tint then
            love.graphics.setColor(tint[1] / 255, tint[2] / 255, tint[3] / 255,
              band or 1)
          else
            love.graphics.setColor(1, 1, 1, band or 1)
          end
          -- the height of the caption, not of the margin above the grid
          local capH = math.min(L.gridY - 2, CAPTION_BAND)
          if not L.full then
            love.graphics.rectangle("fill", 0, 0, L.w, capH)
          end
          love.graphics.rectangle("fill", 0, footerY() - 2, L.w, L.h - footerY() + 2)
        end
        love.graphics.setColor(0, 0, 0, 1)
      end

      local set = list()
      local total = cols() * rows()
      local onHeader = self.mode == "box" and self.header

      local title
      if self.mode == "box" then
        title = Strings("BOX %d %d/%d", game.save.currentBox,
          #set, Boxes.CAPACITY)
      else
        title = Strings("PARTY %d/%d", #set, Party.MAX)
      end
      local hint = self.mode == "box" and not L.full and Strings("MENU") or nil
      local hintW = hint and Font.width(hint) or 0
      local hintX = layout(game).w - TEXT_X - hintW

      -- the title yields to the MENU button
      local shownTitle = hint
        and fitTo(title, hintX - TEXT_X - 6)
        or fit(title)
      if not (L.full and self.mode == "box") then
        caption(shownTitle, TEXT_X, 2)
      end

      if hint then
        caption(hint, hintX, 2)
        outline(hintX - 3, 0, hintW + 6, 11)
      end

      -- The cursor on the header: an outline to the button's far edge. In full
      -- screen it goes around the panel's own name instead.
      if onHeader and not (L.full and self.mode == "box") then
        local right = hint and (hintX + hintW + 3)
          or (TEXT_X + Font.width(shownTitle) + 2)
        outline(TEXT_X - 2, 0, right - (TEXT_X - 2), 11)
      end

      local function drawCells(panel, cells)
        for i0 = 0, total - 1 do
          local x, y = cellRect(i0, nil, panel)
          local mon = cells[i0 + 1]
          drawCellWash(x, y, layout(game).cell)
          love.graphics.setColor(0, 0, 0, 0.25)
          outline(x, y, layout(game).cell, layout(game).cell)
          love.graphics.setColor(1, 1, 1, 1)
          if mon then drawPic(mon, x, y) end
          love.graphics.setColor(0, 0, 0, 1)
          if mon then drawMarks(mon, x, y) end
          -- a ticked slot, in MOVE MANY: a filled corner
          if self.moveMany and self.many[i0 + 1]
             and game.save.currentBox == self.manyBox
             and (panel == nil or panelBox(panel) == self.manyBox) then
            local size = math.max(4, math.floor(L.cell / 4))
            love.graphics.setColor(0, 0, 0, 0.75)
            love.graphics.rectangle("fill", x + 1, y + 1, size, size)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.rectangle("fill", x + 2, y + 2, size - 2, size - 2)
            love.graphics.setColor(0, 0, 0, 1)
          end
        end
      end

      if L.full and self.mode == "box" then
        for p = 0, panelsShown(L) - 1 do
          local boxNum = panelBox(p)
          local cells = game.save.boxes[boxNum] or {}
          local ox, oy = panelOrigin(L, p)
          local name = Strings("%s %d/%d", boxName(boxNum), #cells,
            Boxes.CAPACITY)
          local shown = fitTo(name, (L.panelW or PANEL_W) - 8)
          caption(shown, ox, oy)
          if self.header and p == (self.panel or 0) then
            outline(ox - 2, oy - 2, Font.width(shown) + 4, 12)
          end
          drawCells(p, cells)
        end
      else
        drawCells(nil, set)
      end

      -- Cursor last, over the art it points at: corner brackets, scaled with the
      -- cell.
      local cx, cy = cellRect(self.row * cols() + self.col, nil, self.panel)
      if not onHeader then
        local cell = layout(game).cell
        local t = math.max(1, math.floor(cell / 14))
        local arm = math.floor(cell / 3)
        local x0, y0 = cx - t, cy - t
        local x1, y1 = cx + cell, cy + cell
        local function bracket(bx, by, dx, dy)
          love.graphics.rectangle("fill", bx, by, dx * arm, t)
          love.graphics.rectangle("fill", bx, by, t, dy * arm)
        end
        love.graphics.rectangle("fill", x0, y0, arm, t)
        love.graphics.rectangle("fill", x0, y0, t, arm)
        love.graphics.rectangle("fill", x1 - arm + t, y0, arm, t)
        love.graphics.rectangle("fill", x1, y0, t, arm)
        love.graphics.rectangle("fill", x0, y1, arm, t)
        love.graphics.rectangle("fill", x0, y1 - arm + t, t, arm)
        love.graphics.rectangle("fill", x1 - arm + t, y1, arm, t)
        love.graphics.rectangle("fill", x1, y1 - arm + t, t, arm)
      end

      -- the carried mon rides just above the cursor
      if self.held then
        love.graphics.setColor(1, 1, 1, 1)
        drawPic(self.held.mon, cx, cy - 10)
        love.graphics.setColor(0, 0, 0, 1)
      end

      local pickId, pickBy = paperPickLine()
      if pickId then
        caption(fit(pickId), TEXT_X, footerY())
        local w = Font.width(pickBy)
        caption(pickBy, layout(game).w - TEXT_X - w, footerY())
        drawMarkWindow()
        if self.news then drawNews() end
        return
      end

      local line
      if self.notice then
        local now = love.timer and love.timer.getTime() or 0
        if now - self.noticeAt < 1.5 then line = self.notice else self.notice = nil end
      end
      if not line and self.markMode then
        line = Strings("MARK MODE B:DONE")
      end
      if not line then
        -- on the header no cell is selected
        local mon = self.held and self.held.mon
          or (not onHeader and set[index()])
        if mon then
          -- an egg shows no level (#8)
          if mon.isEgg then
            line = nameOf(game, mon)
          else
            line = Strings("%s :L%d", nameOf(game, mon), mon.level or 0)
          end
        elseif onHeader then
          line = Strings("A:BOX MENU B:EXIT")
        elseif self.mode == "box" then
          line = layout(game).full
            and Strings("UP:BOX NAME SEL:PARTY")
            or Strings("SEL:PARTY B:EXIT")
        else
          line = Strings("SEL:BOX B:EXIT")
        end
      end
      caption(fit(line), TEXT_X, footerY())

      drawMarkWindow()
      if self.news then drawNews() end
    end

    say(Strings("UP: BOX MENU"))

    return self
  end

  -- ------- TOUCH
  --
  -- A pointer that begins on a virtual control belongs to the pad and never
  -- reaches this hook. `live` is the grid on screen; it only answers while it
  -- is the top of the stack.
  local live = nil

  do
    local TAP_SLOP = 12
    local DRAG_STEP = 40   -- travel that turns a drag into one box
    local DRAG_MAX = 3     -- a teleported pointer arrives as ONE huge delta
                           -- and would otherwise fling through every box
    local PINCH_STEP = 48

    local fingers, pinch = {}, nil

    local function count()
      local n = 0
      for _ in pairs(fingers) do n = n + 1 end
      return n
    end

    local function onTop(game)
      if not live then return false end
      local ok, top = pcall(function() return game.stack:top() end)
      return ok and top == live
    end

    local function touchOn()
      local ok, v = pcall(function() return mod.options:get("touch") end)
      return ok and v == true
    end

    local setGrid = setGridChoice

    local function beginPinch()
      if pinch or count() < 2 then return end
      local ids = {}
      for id in pairs(fingers) do ids[#ids + 1] = id end
      local a, b = fingers[ids[1]], fingers[ids[2]]
      local dx, dy = a.x - b.x, a.y - b.y
      local gap = math.sqrt(dx * dx + dy * dy)
      if gap < 16 then return end
      pinch = { a = ids[1], b = ids[2], gap = gap }
    end

    local function updatePinch()
      if not pinch then return false end
      local a, b = fingers[pinch.a], fingers[pinch.b]
      if not (a and b) then pinch = nil; return false end
      local dx, dy = a.x - b.x, a.y - b.y
      local gap = math.sqrt(dx * dx + dy * dy)
      local moved = gap - pinch.gap
      if math.abs(moved) < PINCH_STEP then return false end
      pinch.gap = gap
      return setGrid(moved > 0 and "big" or "classic")
    end

    mod.hooks:wrap("input.pointer", function(next, game, ev)
      if not (ev and touchOn() and onTop(game)) then return next(game, ev) end

      if ev.phase == "pressed" then
        if not ev.insideGame then return next(game, ev) end
        -- window units onto this screen's own surface
        local ux, uy = live.toUI(ev.gameX, ev.gameY)
        fingers[ev.id] = { x = ux, y = uy, x0 = ux, y0 = uy, moved = false }
        beginPinch()
        return next(game, ev)
      end

      local f = fingers[ev.id]
      if not f then return next(game, ev) end

      if ev.phase == "moved" then
        f.x, f.y = live.toUI(ev.gameX, ev.gameY)
        if math.abs(f.x - f.x0) > TAP_SLOP
           or math.abs(f.y - f.y0) > TAP_SLOP then
          f.moved = true
        end
        if count() >= 2 then
          if not pinch then beginPinch() end
          if updatePinch() then return true end
          return next(game, ev)
        end
        -- Both axes are offered; the screen decides which one its layout scrolls.
        local dx, dy = f.x - f.x0, f.y - f.y0
        local axis = (math.abs(dy) > math.abs(dx)) and "y" or "x"
        local travel = (axis == "y") and dy or dx
        local steps = math.floor(math.abs(travel) / DRAG_STEP)
        if steps > 0 and live.touchScroll then
          steps = math.min(steps, DRAG_MAX)
          f.x0, f.y0 = f.x, f.y
          local dir = travel > 0 and -1 or 1
          local moved = false
          for _ = 1, steps do
            if live.touchScroll(dir, axis) then moved = true end
          end
          if moved then return true end
        end
        return next(game, ev)
      end

      if ev.phase == "released" or ev.phase == "cancelled" then
        local wasPinch = pinch ~= nil
        fingers[ev.id] = nil
        if pinch and (ev.id == pinch.a or ev.id == pinch.b) then pinch = nil end
        if ev.phase == "cancelled" or f.moved or wasPinch then
          return next(game, ev)
        end
        if not live.hitAt then return next(game, ev) end
        local slot, panel = live.hitAt(f.x, f.y)
        if slot == nil then return next(game, ev) end
        if live.touchTap and live.touchTap(slot, panel) then return true end
        return next(game, ev)
      end

      return next(game, ev)
    end)
  end

  mod.content.screens:register(SCREEN, { new = function(game)
    local screen = newScreen(game)
    live = screen
    return screen
  end })

  -- Both hooks call next first, so another mod's row survives.

  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    local out = next(game, items)
    if type(out) ~= "table" or not onStart() then return out end
    return mod.ui.insertBefore(out, "SAVE", {
      label = Strings("BOXES"),
      onSelect = function() mod.ui.push(game, SCREEN) end,
    })
  end)

  -- The row is "SOMEONE'S PC" until you meet Bill and "BILL'S PC" after.
  local BOX_ROWS = { "BILL'S PC", "SOMEONE'S PC" }

  mod.hooks:wrap("ui.pc.items", function(next, game, items)
    local out = next(game, items)
    if type(out) ~= "table" or not onPC() then return out end
    local row = {
      label = Strings("BOXES"),
      onSelect = function() mod.ui.push(game, SCREEN) end,
    }
    if isGen2(game) then
      -- On Gold this hook fires at the storage system and at the player's item
      -- PC; only the storage menu has a row with id "changebox".
      local isStorage = false
      for _, entry in ipairs(out) do
        if entry.id == "changebox" then
          isStorage = true
          break
        end
      end
      if not isStorage then return out end
      table.insert(out, 1, row)
      return out
    end
    for _, anchor in ipairs(BOX_ROWS) do
      for _, entry in ipairs(out) do
        if entry.label == anchor then
          return mod.ui.insertAfter(out, anchor, row)
        end
      end
    end
    table.insert(out, 1, row)
    return out
  end)
end
