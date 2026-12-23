-- Gen 3 boot: what the mod shows of a Pokemon and does with several, on all
-- five carts. Run from the engine root: luajit mods/gen3_box/tests/gen3_storage_test.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
if not _G.love then _G.love = require("tests.love_stub") end
local T = require("tests.modkit")
local SaveData = require("src.core.SaveData")
local GameVersion = require("src.core.GameVersion")
local Runtime = require("src.mods.Runtime")
local DIR = "mods/gen3_box"
local CARTS = { "ruby", "sapphire", "emerald", "firered", "leafgreen" }

local BoxStorageUI, PcChrome, Storage
local panelDrawn -- how often the cart's own panel ran under the mod's

local function load(cart, options)
  for _, name in ipairs({ "src.ui.game3.box_storage_ui", "src.ui.game3.pc_chrome" }) do
    package.loaded[name] = nil
  end
  -- the cart's drawing needs its ROM: what the mod adds to it does not
  PcChrome = require("src.ui.game3.pc_chrome")
  panelDrawn = 0
  PcChrome.drawLeftDataPanel = function() panelDrawn = panelDrawn + 1 end
  PcChrome.drawWallpaper, PcChrome.textColors = function() end, function() return {}, {}, {} end
  PcChrome._game = cart
  local real, realGet = SaveData.loadOptions, GameVersion.get
  SaveData.loadOptions = function(fs)
    local o = real(fs); o.mods = o.mods or {}; o.mods.gen3_box = true
    o.modOptions = { gen3_box = options or {} }
    return o
  end
  GameVersion.get = function() return cart end
  local run = T.sdk.loadMod(DIR, { generation = 3, data = T.sdk.gen3Data() })
  SaveData.loadOptions, GameVersion.get = real, realGet
  T.eq(run.mod and run.mod.state, "loaded", cart .. " loads: " .. tostring(run.errors[1]))
  BoxStorageUI = require("src.ui.game3.box_storage_ui")
  Storage = require("src.core.game3.storage")
  local session = { version = cart, party = {} }
  local storage = Storage.ensure(session)
  storage.currentBox = 1
  BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil
  BoxStorageUI.mode = "browse"
  return run, session, storage
end

local function press(key)
  BoxStorageUI.handleInput({ wasPressed = function(_, k) return k == key end })
end

-- SWITCH BOX, WALLPAPER, ALL BOXES; Ruby and Sapphire have a NAME row before it
local function openAll()
  BoxStorageUI.mode = "box_menu"
  press("down"); press("down")
  if PcChrome._game == "ruby" or PcChrome._game == "sapphire" then press("down") end
  press("a")
end

local function defaultOf(run, key)
  for _, row in ipairs(run.loader.optionSchemas.gen3_box) do
    if row.key == key then return row.default end
  end
end

-- ------- what is on screen, read back from the pixels
--
-- Every filled rectangle at the drawing's own scale, later ones over earlier.
-- The sixth column of a digit is the gap after it.
local DIGITS = {
  ["011100 100010 100010 100010 100010 011100"] = "0", ["001000 011000 001000 001000 001000 011100"] = "1",
  ["111100 000010 000010 011100 100000 111110"] = "2", ["111100 000010 011100 000010 000010 111100"] = "3",
  ["001100 010100 100100 111110 000100 000100"] = "4", ["111110 100000 111100 000010 000010 111100"] = "5",
  ["011100 100000 111100 100010 100010 011100"] = "6", ["111110 000010 000100 001000 001000 001000"] = "7",
  ["011100 100010 011100 100010 100010 011100"] = "8", ["011100 100010 100010 011110 000010 011100"] = "9",
}
local function record(paint)
  local pixels, ink = {}, 0
  local G = love.graphics
  local realRect, realColor = G.rectangle, G.setColor
  G.setColor = function(r, g, b) ink = (r == 1 and g == 1 and b == 1) and "white" or "other" end
  G.rectangle = function(mode, x, y, w, h)
    if mode ~= "fill" or w * h > 20000 then return end
    for py = y, y + h - 1 do for px = x, x + w - 1 do pixels[py * 4096 + px] = ink end end
  end
  local ok, err = pcall(paint)
  G.rectangle, G.setColor = realRect, realColor
  if not ok then error(err, 0) end
  return pixels
end
-- every number printed in white, left to right and top to bottom
local function numbers(pixels)
  local out = {}
  local function digitAt(x, y)
    local rows, any = {}, false
    for row = 0, 5 do
      local bits = ""
      for col = 0, 5 do
        local lit = pixels[(y + row) * 4096 + x + col] == "white"
        bits, any = bits .. (lit and "1" or "0"), any or lit
      end
      if not any then return nil end -- no digit starts with an empty row
      rows[#rows + 1] = bits
    end
    return DIGITS[table.concat(rows, " ")]
  end
  for y = 0, 110 do
    local x = 0
    while x < 240 do
      local text = ""
      while true do
        local ch = digitAt(x, y)
        if not ch then break end
        text, x = text .. ch, x + 6
      end
      if text ~= "" then out[#out + 1] = tonumber(text) else x = x + 1 end
    end
  end
  return table.concat(out, " ")
end

local function trained()
  return { species = 25, level = 50, nickname = "PIKA",
    ivs = { hp = 31, atk = 0, def = 12, spa = 27, spd = 8, spe = 19 },
    evs = { hp = 4, atk = 0, def = 6, spa = 252, spd = 16, spe = 232 } }
end
local TALL = "31 4 0 0 12 6 27 252 8 16 19 232 510"
local WIDE = "31 0 12 27 8 19 4 0 6 252 16 232 510"

-- ------- SHOW IV/EV
for _, cart in ipairs(CARTS) do
  for _, case in ipairs({ { "default", nil, true }, { "on", true, true }, { "off", false, false } }) do
    local label, value, shown = cart .. ", SHOW IV/EV " .. case[1], case[2], case[3]
    local run, session, storage = load(cart, { gen3_ivev = value })
    T.eq(defaultOf(run, "gen3_ivev"), true, label .. ": the row ships on")
    local mon = trained()

    -- the cart's own 240x160 screen
    local drawn = numbers(record(function() PcChrome.drawLeftDataPanel(mon, 0, 0) end))
    T.eq(drawn, shown and TALL or "", label .. ": the cart's PKMN DATA panel")
    T.check(panelDrawn > 0, label .. ": over the cart's own panel, still drawn")
    mon.isEgg = true
    T.eq(numbers(record(function() PcChrome.drawLeftDataPanel(mon, 0, 0) end)), "",
      label .. ": an egg shows no value on the panel")
    T.eq(numbers(record(function() PcChrome.drawLeftDataPanel(nil, 0, 0) end)), "",
      label .. ": nor does an empty slot")
    mon.isEgg = nil

    -- the ALL BOXES card, upright and wide
    storage.boxes[1].mons[1] = mon
    storage.currentBox = 1
    openAll()
    local Viewport = require("src.render.GameViewport")
    local realSize = Viewport.dimensions
    for _, screen in ipairs({ { 400, 800, WIDE }, { 1280, 960, TALL } }) do
      Viewport.dimensions = function() return screen[1], screen[2] end
      local function card()
        return numbers(record(function()
          Runtime.call("render.hud", function() end, {}, { width = screen[1], height = screen[2] })
        end))
      end
      local where = label .. ": the " .. screen[1] .. "x" .. screen[2] .. " card"
      T.eq(card(), shown and screen[3] or "", where)
      mon.isEgg = true
      T.eq(card(), "", where .. " says nothing of an egg")
      mon.isEgg = nil
    end
    Viewport.dimensions = realSize
    T.eq(mon.evs.spa, 252, label .. ": showing changes nothing")
    run.release()
  end
end

-- a Pokemon with no EVs yet reads as zeros, as the game counts it
do
  local run = load("firered")
  T.eq(numbers(record(function() PcChrome.drawLeftDataPanel({ species = 1, level = 5 }, 0, 0) end)),
    "0 0 0 0 0 0 0 0 0 0 0 0 0", "no IV or EV table is all zeros")
  run.release()
  run = load("emerald", { gen3_card = false })
  openAll()
  T.eq(numbers(record(function()
    Runtime.call("render.hud", function() end, {}, { width = 1280, height = 960 })
  end)), "", "PKMN DATA CARD off: no table on ALL BOXES either")
  run.release()
end

T.finish("gen3_storage")
