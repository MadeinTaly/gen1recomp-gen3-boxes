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
  require("src.ui.game3.box_storage_ui").draw = function() end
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

-- ------- BOX TOOLS, driven by what the popup says
local Window = require("src.ui.game3.window")
local Pokemon = require("src.core.game3.pokemon")
Window.stdFrame = function() end
local function popup()
  local lines, cursor, title = {}, nil, nil
  Window.cursorPx = function(_, y) cursor = y end
  Window.printPx = function(text, _, y, opts)
    if opts and opts.small then title = text else lines[#lines + 1] = { text = text, y = y } end
  end
  BoxStorageUI.draw()
  local at, all = nil, {}
  for i, line in ipairs(lines) do
    all[i] = line.text
    if line.y == cursor then at = line.text end
  end
  return at, title, table.concat(all, "|"), lines
end
-- down to the row and A; false, and out with B, when the list has no such row
local function pick(...)
  for _, label in ipairs({ ... }) do
    local seen = {}
    while popup() ~= label do
      local at = popup()
      if seen[at] or at == nil then press("b"); return false end
      seen[at] = true
      press("down")
    end
    press("a")
  end
  return true
end
local function tools(...)
  BoxStorageUI.mode = "box_menu"
  return pick("BOX TOOLS", ...)
end
local function answer()
  local _, title = popup()
  press("a")
  BoxStorageUI.draw()
  return title
end
local function mons(n, from)
  local out = {}
  for i = 1, n do out[i] = { species = (from or 1) + i - 1, level = i, hp = 20, maxHp = 20, moves = {} } end
  return out
end
local function census(session)
  local seen, list, whole = {}, {}, #session.party <= 6
  local function count(m)
    if seen[m] then whole = false end
    seen[m], list[#list + 1] = true, tostring(m)
  end
  for i, m in pairs(session.party) do
    if i > #session.party then whole = false end
    count(m)
  end
  for _, box in ipairs(session.storage.boxes) do
    for slot, m in pairs(box.mons) do
      if slot < 1 or slot > 30 then whole = false end
      count(m)
    end
  end
  table.sort(list)
  return table.concat(list, ","), whole
end
local function numbersIn(box)
  local out = {}
  for slot = 1, 30 do if box.mons[slot] then out[#out + 1] = slot .. ":" .. box.mons[slot].species end end
  return table.concat(out, " ")
end

for _, cart in ipairs(CARTS) do
  -- each row: at the default, on, off
  for key, label in pairs({ moveMany = "MOVE MANY" }) do
    for _, value in ipairs({ "default", true, false }) do
      local options = {}
      if value ~= "default" then options[key] = value end
      local run = load(cart, options)
      T.eq(defaultOf(run, key), false, cart .. ": " .. label .. " ships off")
      BoxStorageUI.mode = "box_menu"
      local _, _, rows, lines = popup()
      T.eq(rows:find("BOX TOOLS", 1, true) ~= nil, value == true,
        cart .. ": " .. label .. " " .. tostring(value) .. ": BOX TOOLS in the box menu")
      T.check(lines[#lines].y + 14 <= 160, cart .. ": every row of the box menu is on screen")
      if value == true then
        press("down"); press("up")
        pick("BOX TOOLS")
        local _, _, list = popup()
        T.eq(list, label, cart .. ": and it holds " .. label .. " alone")
      end
      run.release()
    end
  end

  -- ------- MOVE MANY
  do
    local run, session, storage = load(cart, { moveMany = true })
    session.party = mons(1, 200)
    local boxes, team = storage.boxes, mons(5)
    boxes[1].mons = { [1] = team[1], [2] = team[2], [4] = team[3], [30] = team[4] }
    boxes[2].mons = { [2] = team[5] }
    local all = census(session)
    local function same(what)
      local now, whole = census(session)
      T.check(now == all and whole, cart .. ": " .. what .. ": nobody lost or doubled")
    end
    T.check(tools("MOVE MANY"), cart .. ": MOVE MANY from the box menu")
    press("a"); press("right"); press("right"); press("a")  -- slot 1, then the empty 3
    press("right"); press("a")                                -- slot 4
    T.eq(numbersIn(boxes[1]), "1:1 2:2 4:3 30:4", cart .. ": ticking moves nobody")
    press("start")
    T.eq(numbersIn(boxes[1]), "1:1 2:2 4:3 30:4", cart .. ": START on their own box moves nobody")
    for _ = 1, 3 do press("right") end                       -- into box 2
    press("start")
    T.eq(numbersIn(boxes[1]), "2:2 30:4", cart .. ": the ticked ones leave, the others keep their slots")
    T.eq(numbersIn(boxes[2]), "1:1 2:5 3:3", cart .. ": into the free slots, over nobody")
    same("MOVE MANY")
    -- no room for all: 28 there, three ticked here
    boxes[3].mons = mons(28, 50)
    all = census(session)
    press("a"); press("right"); press("a"); press("right"); press("a")
    for _ = 1, 4 do press("right") end                       -- box 3
    press("start")
    T.eq(numbersIn(boxes[2]), "1:1 2:5 3:3", cart .. ": no room for all, nobody moves")
    T.eq(Storage.countBoxMons(storage, 3), 28, cart .. ": nor arrives")
    same("a full box")
    -- B ends the mode, not the view; A picks up again
    press("b"); press("a")
    T.eq(Storage.countBoxMons(storage, 3), 27, cart .. ": after B, A is PICK UP again")
    press("b")
    same("cancelled")
    run.release()
    run = load(cart, { moveMany = true, fullscreen = false })
    BoxStorageUI.mode = "box_menu"
    local _, _, rows = popup()
    T.check(not rows:find("BOX TOOLS", 1, true), cart .. ": without ALL BOXES there is nowhere to tick")
    run.release()
  end
end

T.finish("gen3_storage")
