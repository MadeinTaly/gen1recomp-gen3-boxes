-- Nobody is lost or doubled, whatever is pressed: long runs of random keys and
-- fingers on every game, from fixed seeds so that a failure repeats.
-- Run from the engine root: luajit mods/gen3_box/tests/random_play_test.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
if not _G.love then _G.love = require("tests.love_stub") end
local T = require("tests.modkit")
local Data = require("src.core.Data")
Data:load()
local SaveData = require("src.core.SaveData")
local GameVersion = require("src.core.GameVersion")
local Runtime = require("src.mods.Runtime")
local Viewport = require("src.render.GameViewport")
local DIR = os.getenv("GEN3_BOX_DIR") or "mods/gen3_box"
local STEPS, CHECK_EVERY = 4000, 25
local SEED = tonumber(os.getenv("SEED") or 1000)

local function dice(seed)
  return function(n)
    seed = (seed * 16807) % 2147483647
    return seed % n + 1
  end
end

-- every Pokemon carries its own `tag`; the sorted tags are who is there
local function census(lists)
  local tags = {}
  for _, list in ipairs(lists) do
    for _, mon in pairs(list) do tags[#tags + 1] = ("%04d"):format(mon.tag) end
  end
  table.sort(tags)
  return table.concat(tags, " ")
end

local function pointer(game, roll, down)
  local w, h = Viewport.dimensions()
  local id = roll(4) == 1 and "two" or "one"
  local phase = "pressed"
  if down[id] then
    phase = ({ "moved", "moved", "released", "released", "cancelled" })[roll(5)]
  end
  down[id] = (phase == "pressed" or phase == "moved") or nil
  Runtime.call("input.pointer", function() return false end, game,
    { phase = phase, id = id, insideGame = true, gameX = roll(w) - 1, gameY = roll(h) - 1 })
end

-- ------- Gen 3
local KEYS = { "a", "a", "a", "a", "b", "start", "select", "l", "r",
               "left", "right", "right", "up", "down", "down" }

for index, cart in ipairs({ "ruby", "sapphire", "emerald", "firered", "leafgreen" }) do
  for _, name in ipairs({ "src.ui.game3.box_storage_ui", "src.ui.game3.pc_chrome" }) do
    package.loaded[name] = nil
  end
  -- the cart's drawing needs its ROM
  require("src.ui.game3.box_storage_ui").draw = function() end
  local realLoad, realGet = SaveData.loadOptions, GameVersion.get
  SaveData.loadOptions = function(fs)
    local o = realLoad(fs)
    o.mods = o.mods or {}
    o.mods.gen3_box = true
    o.modOptions = { gen3_box = { moveMany = true, presets = true, livingDex = true } }
    return o
  end
  GameVersion.get = function() return cart end
  local run = T.sdk.loadMod(DIR, { generation = 3, data = T.sdk.gen3Data() })
  SaveData.loadOptions, GameVersion.get = realLoad, realGet
  T.eq(run.mod and run.mod.state, "loaded", cart .. " loads")
  local UI = require("src.ui.game3.box_storage_ui")
  local Storage = require("src.core.game3.storage")
  -- RELEASE is the one row that loses a Pokemon on purpose
  local ReleaseSeq = require("src.ui.game3.release_seq")
  local realStart = ReleaseSeq.start
  ReleaseSeq.start = function() end
  -- names and messages come from the ROM
  local RomText = require("src.core.game3.rom_text")
  local realPlain = RomText.plain
  RomText.plain = function() return "TEXT" end
  local Summary = require("src.ui.game3.summary_menu")
  local realSummary = Summary.openMenu
  Summary.openMenu = function() end
  local Pokemon = require("src.core.game3.pokemon")
  local realName = Pokemon.name
  Pokemon.name = function(species) return "MON" .. tostring(species) end

  local roll = dice(SEED + index)
  local session = { version = cart, party = {} }
  local storage = Storage.ensure(session)
  local tag = 0
  local function mon()
    tag = tag + 1
    return { species = tag % 60 + 1, level = tag % 100 + 1, hp = 20, maxHp = 20, moves = {},
             tag = tag, isEgg = tag % 17 == 0 or nil }
  end
  for i = 1, 6 do session.party[i] = mon() end
  session.party[6].isEgg = nil
  for b, box in ipairs(storage.boxes) do
    -- full, nearly full, sparse and empty ones
    local fill = ({ 30, 29, 8, 0 })[b % 4 + 1]
    for slot = 1, 30 do if slot <= fill then box.mons[slot] = mon() end end
  end
  UI.open, UI._session, UI._presentation, UI.mode = true, session, nil, "browse"

  local function press(key) UI.handleInput({ wasPressed = function(_, k) return k == key end }) end
  local function everyone()
    local lists = { session.party }
    for _, box in ipairs(storage.boxes) do lists[#lists + 1] = box.mons end
    if UI.holdingMon then lists[#lists + 1] = { UI.holdingMon } end
    return census(lists)
  end
  local function allBoxes()
    UI.open, UI.mode = true, "box_menu"
    for _ = 1, (cart == "ruby" or cart == "sapphire") and 3 or 2 do press("down") end
    press("a")
  end

  -- half of the rounds are spent in MOVE MANY, reached by the row's own name
  local Window = require("src.ui.game3.window")
  Window.stdFrame = function() end
  local function rowUnderCursor()
    local lines, cursor = {}, nil
    Window.cursorPx = function(_, y) cursor = y end
    Window.printPx = function(text, _, y, opts) if not (opts and opts.small) then lines[y] = text end end
    UI.draw()
    return lines[cursor]
  end
  local function moveMany()
    UI.open, UI.mode = true, "box_menu"
    for _, label in ipairs({ "BOX TOOLS", "MOVE MANY" }) do
      for _ = 1, 20 do if rowUnderCursor() ~= label then press("down") end end
      if rowUnderCursor() ~= label then return false end
      press("a")
    end
    return true
  end

  local before, down, moved, bad = everyone(), {}, 0, nil
  local layoutBefore = {}
  for b, box in ipairs(storage.boxes) do for s, m in pairs(box.mons) do layoutBefore[m.tag] = b * 100 + s end end
  allBoxes()
  for step = 1, STEPS do
    local ok, err = pcall(function()
      if roll(3) == 1 then pointer({}, roll, down) else press(KEYS[roll(#KEYS)]) end
    end)
    if not ok then bad = "step " .. step .. ": " .. tostring(err); break end
    if step % CHECK_EVERY == 0 then
      -- put down whatever is in hand, then count
      for id in pairs(down) do
        Runtime.call("input.pointer", function() return false end, {},
          { phase = "cancelled", id = id, insideGame = true, gameX = 0, gameY = 0 })
      end
      down = {}
      for _ = 1, 12 do if UI.open then press("b") end end
      if everyone() ~= before then bad = "step " .. step .. ": somebody lost or doubled"; break end
      local count = #session.party
      for i in pairs(session.party) do if i > count then bad = "step " .. step .. ": a hole in the party" end end
      if count < 1 or count > 6 then bad = "step " .. step .. ": a party of " .. count end
      for _, box in ipairs(storage.boxes) do
        for slot in pairs(box.mons) do if slot < 1 or slot > 30 then bad = "step " .. step .. ": slot " .. slot end end
      end
      if bad then break end
      if roll(2) == 1 then allBoxes()
      elseif not moveMany() then bad = "step " .. step .. ": no MOVE MANY row"; break end
    end
  end
  T.eq(bad, nil, cart .. ": " .. STEPS .. " random presses lose nobody")
  for b, box in ipairs(storage.boxes) do
    for s, m in pairs(box.mons) do if layoutBefore[m.tag] ~= b * 100 + s then moved = moved + 1 end end
  end
  T.check(moved > 5, cart .. ": and the run did move Pokemon (" .. moved .. ")")
  ReleaseSeq.start, Pokemon.name, RomText.plain = realStart, realName, realPlain
  Summary.openMenu = realSummary
  run.release()
end

-- ------- Gen 1 and Gold
for generation = 1, 2 do
  local name = generation == 1 and "Gen 1" or "Gold"
  local D = T.fixtures.fresh()
  setmetatable(D, { __index = function(_, k)
    local v = Data[k]
    if type(v) == "function" then return v end
  end })
  local run = T.sdk.loadMod(DIR, { data = D, generation = generation })
  T.eq(run.mod and run.mod.state, "loaded", name .. " loads")
  local options = { fullscreen = false, moveMany = true, presets = true, heal = false }
  run.loader.modOptions = { gen3_box = options }
  run.loader.modSave = { gen3_box = { newsSeen = "99999.0.0" } }

  local tag, SPECIES = 0, { "FIXMON_A", "FIXMON_B", "FIXMON_C" }
  local function mon()
    tag = tag + 1
    return { species = SPECIES[tag % 3 + 1], level = tag % 100 + 1, hp = 20, tag = tag, moves = {},
             dvs = { attack = tag % 16, defense = 8, speed = 7, special = 6 },
             isEgg = generation == 2 and tag % 17 == 0 or nil }
  end
  local save = { generation = generation, boxes = {}, currentBox = 1, party = {}, options = {} }
  for i = 1, 6 do save.party[i] = mon() end
  for b = 1, generation == 1 and 12 or 14 do
    save.boxes[b] = {}
    for i = 1, ({ 20, 19, 6, 0 })[b % 4 + 1] do save.boxes[b][i] = mon() end
  end
  local states, pressed = {}, {}
  local game = { data = D, save = save }
  game.stack = { states = states,
    push = function(_, state) states[#states + 1] = state end,
    pop = function() return table.remove(states) end,
    top = function() return states[#states] end }
  game.input = { wasPressed = function(_, key) return pressed[key] end,
                 isDown = function() return false end }
  local screen
  local function open()
    screen = D.screens.Gen3Box.new(game)
    states[1] = screen
    if screen.enter then screen:enter() end
  end
  local function press(key)
    pressed = { [key] = true }
    local top = states[#states]
    if top and top.update then top:update(0) end
    pressed = {}
  end
  local function everyone()
    local lists = { save.party }
    for _, box in ipairs(save.boxes) do lists[#lists + 1] = box end
    if screen.held then lists[#lists + 1] = { screen.held.mon } end
    return census(lists)
  end

  local roll, down, bad = dice(SEED + 10 + generation), {}, nil
  open()
  local before, first = everyone(), {}
  for b, box in ipairs(save.boxes) do for _, m in ipairs(box) do first[m.tag] = b end end
  for step = 1, STEPS do
    if step % 500 == 0 then options.fullscreen = not options.fullscreen end
    if step % 40 == 0 and states[#states] == screen and not screen.held then
      screen.moveMany, screen.many = step % 80 == 0, {}
      screen.manyBox = screen.moveMany and save.currentBox or nil
    end
    local ok, err = pcall(function()
      if roll(3) == 1 then pointer(game, roll, down) else press(KEYS[roll(#KEYS)]) end
      if #states == 0 then open() end
    end)
    if not ok then bad = "step " .. step .. ": " .. tostring(err); break end
    if everyone() ~= before then bad = "step " .. step .. ": somebody lost or doubled"; break end
    if #save.party < 1 or #save.party > 6 then bad = "step " .. step .. ": a party of " .. #save.party; break end
    for b, box in ipairs(save.boxes) do
      if #box > 20 then bad = "step " .. step .. ": " .. #box .. " in box " .. b end
    end
    if bad then break end
  end
  T.eq(bad, nil, name .. ": " .. STEPS .. " random presses lose nobody")
  local moved = 0
  for b, box in ipairs(save.boxes) do
    for _, m in ipairs(box) do if first[m.tag] ~= b then moved = moved + 1 end end
  end
  T.check(moved > 5, name .. ": and the run did move Pokemon (" .. moved .. ")")
  -- B refuses to leave with one in hand and no room; a stack cleared from
  -- outside does not ask, and still has to find it a place
  if not screen.held then screen.held = { mon = table.remove(save.party), from = "party" } end
  states[1] = nil
  screen:exit()
  T.eq(screen.held, nil, name .. ": thrown off the screen, the hand is emptied")
  T.eq(everyone(), before, name .. ": and everybody in")
  run.release()
end

T.finish("random_play")
