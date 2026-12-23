-- Gen 3 boot: extra wallpapers, skins and pointers in the cart's own PC.
-- Run from the engine root: luajit mods/gen3_box/tests/gen3_wallpapers_test.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local T = require("tests.modkit")
local SaveData = require("src.core.SaveData")
local DIR = "mods/gen3_box"

local LAST_WALLPAPER = 118 -- PESTO, the last of the mod's eighteen

local function load(options)
  -- each load patches the PC's modules: start from fresh ones, as a boot
  -- does, or the patches of an earlier load would still sit underneath
  package.loaded["src.ui.game3.box_storage_ui"] = nil
  package.loaded["src.ui.game3.pc_chrome"] = nil
  local real = SaveData.loadOptions
  SaveData.loadOptions = function(fs)
    local o = real(fs); o.mods = o.mods or {}; o.mods.gen3_box = true
    o.modOptions = { gen3_box = options or {} }
    return o
  end
  local run = T.sdk.loadMod(DIR, { generation = 3, data = T.sdk.gen3Data() })
  SaveData.loadOptions = real
  return run
end

local function openAll()
  local B = require("src.ui.game3.box_storage_ui")
  B.mode = "box_menu"
  B.handleInput({ wasPressed = function(_, k) return k == "down" end })
  B.handleInput({ wasPressed = function(_, k) return k == "down" end })
  B.handleInput({ wasPressed = function(_, k) return k == "a" end })
end

local function press(key)
  require("src.ui.game3.box_storage_ui").handleInput({ wasPressed = function(_, k) return k == key end })
end

local run = load()
T.eq(run.mod and run.mod.state, "loaded", "gira su gen 3: " .. tostring(run.mod and run.mod.skipReason))
T.eq(#run.errors, 0, "carica senza errori (" .. tostring(run.errors[1]) .. ")")

local BoxStorageUI = require("src.ui.game3.box_storage_ui")
local Storage = require("src.core.game3.storage")

local session = { version = "emerald" }
local storage = Storage.ensure(session)
local box = storage.boxes[storage.currentBox or 1]
BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil

-- ------- wallpapers: a theme, then a wallpaper (the cart's themes first)
BoxStorageUI.mode = "pick_wallpaper"
press("up")   -- from SCENERY 1 (the box's own), wraps to the last theme: RETRO
press("a")    -- RETRO: VAPORWAVE, ARCADE, LIBRARY
press("a")
T.eq(box.wallpaper, 105, "UP dal primo tema arriva a RETRO, A sceglie VAPORWAVE")
T.eq(BoxStorageUI.mode, "browse", "e chiude il picker")

BoxStorageUI.mode = "pick_wallpaper"
press("down") -- opens on RETRO (the box's theme), wraps to SCENERY 1
press("a"); press("a")
T.eq(box.wallpaper, 1, "DOWN dall'ultimo tema torna a SCENERY 1, A sceglie FOREST")

BoxStorageUI.mode = "pick_wallpaper"
press("a")    -- into SCENERY 1
press("b")    -- back to the themes, not out of the picker
T.eq(BoxStorageUI.mode, "pick_wallpaper", "B dagli sfondi torna ai temi")
press("b")
T.eq(BoxStorageUI.mode, "browse", "B dai temi chiude")

-- the picker previews: the box wears what the cursor is on, B puts it back
box.wallpaper = 1
BoxStorageUI.mode = "pick_wallpaper"
press("up")   -- RETRO: its first wallpaper, VAPORWAVE, on the box already
T.eq(box.wallpaper, 105, "scorrendo i temi lo sfondo si vede subito sul box")
press("b")
T.eq(box.wallpaper, 1, "B dai temi rimette lo sfondo di prima")
T.eq(BoxStorageUI.mode, "browse", "e chiude")

BoxStorageUI.mode = "pick_wallpaper_group" -- Ruby/Sapphire's theme menu is taken over too
press("b")
T.eq(BoxStorageUI.mode, "browse", "B chiude anche dal menu a gruppi di R/S")
T.eq(box.wallpaper, 1, "e non cambia lo sfondo")

-- ------- box menu: the cart's rows plus SKIN and POINTER before CANCEL
-- SWITCH BOX, WALLPAPER, ALL BOXES, WHAT'S NEW, SKIN, POINTER, CANCEL
BoxStorageUI.mode = "box_menu"
press("down"); press("down"); press("down"); press("down") -- SKIN
press("a")
press("down")                -- ORIGINAL -> MINIMAL, previewed live
press("b")                   -- back to the menu, preview undone
T.eq(BoxStorageUI.mode, "box_menu", "B dalla lista skin torna al menu del box")
press("up"); press("up"); press("up"); press("up") -- back to SWITCH BOX (cursor was left on SKIN)
press("a")                   -- the cart's own row: the cart runs it
T.eq(BoxStorageUI.mode, "pick_box", "SWITCH BOX e' eseguito dal gioco (pick_box)")

-- ------- WHAT'S NEW, Gen 3's own: from the box menu, B closes it
BoxStorageUI.mode = "box_menu"
press("down"); press("down"); press("down") -- WHAT'S NEW
press("a")
T.eq(BoxStorageUI.mode, "browse", "WHAT'S NEW dal menu del box chiude il menu")
press("right"); press("left")   -- turns pages, consumed by the popup
press("b")
T.eq(BoxStorageUI.mode, "browse", "B chiude WHAT'S NEW e torna al box")

-- ------- ALL BOXES: a Pokemon carried from box 1 to box 2
BoxStorageUI.mode = "browse"
local boxes = storage.boxes
local mon = { tag = "moved" }
boxes[1].mons[1], boxes[2].mons[1] = mon, nil
storage.currentBox = 1
openAll()                    -- opens the view on box 1, slot 1
press("a")                   -- picks it up
T.eq(boxes[1].mons[1], nil, "A nella vista prende il Pokemon dallo slot")
for _ = 1, 6 do press("right") end -- off the right edge of box 1: the next box in the grid
press("a")                   -- puts it down
local landed
for b, bx in ipairs(boxes) do for s = 1, 30 do if bx.mons[s] == mon then landed = b end end end
T.check(landed ~= nil and landed ~= 1, "e lo posa in un altro box (" .. tostring(landed) .. ")")
press("a")                   -- picks it up again
press("b")                   -- leaves with it in hand: it goes back
local back
for b, bx in ipairs(boxes) do for s = 1, 30 do if bx.mons[s] == mon then back = b end end end
T.eq(back, landed, "uscendo con un Pokemon in mano torna al suo posto")
T.eq(storage.currentBox, landed, "lo schermo del gioco riapre sul box del cursore")
press("a")                   -- the view is closed: this is the cart's A again
T.check(BoxStorageUI.mode ~= nil, "dopo B l'input torna al gioco")

-- ------- ALL BOXES with the party row: party -> box, and the last one stays
BoxStorageUI.mode = "browse"
local mA, mB = { tag = "A" }, { tag = "B" }
session.party = { mA, mB }
storage.currentBox = 1
boxes[1].mons[1] = nil
openAll()                    -- the view
press("start")               -- the party row, cursor on party slot 1
press("a")                   -- picks A up out of the party
T.eq(#session.party, 1, "dalla riga squadra si prende un Pokemon (la squadra si compatta)")
press("down")                -- into the box under it
press("a")                   -- puts A down in the box
local inBox
for b, bx in ipairs(boxes) do for s = 1, 30 do if bx.mons[s] == mA then inBox = b end end end
T.check(inBox ~= nil, "e lo si posa in un box")
press("up")                  -- back to the party row
press("a")                   -- B is the last one: the cart's rule refuses it
T.eq(#session.party, 1, "l'ultimo Pokemon della squadra non si puo togliere")
press("b")

run.release()

-- ------- EXTRA WALLPAPERS off: the picker is the cart's sixteen
run = load({ gen3_wallpapers = false, gen3_card = false })
T.eq(#run.errors, 0, "carica anche con gli sfondi extra spenti")
BoxStorageUI = require("src.ui.game3.box_storage_ui")
BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil
box.wallpaper = 1
BoxStorageUI.mode = "pick_wallpaper"
press("up"); press("a"); press("a")
T.check(box.wallpaper < 101, "con l'opzione spenta UP dal primo resta tra quelli del gioco (" .. box.wallpaper .. ")")

-- PKMN DATA CARD off: the view still opens and works without the card
BoxStorageUI.mode = "browse"
press("select")
press("b")
T.eq(BoxStorageUI.mode, "browse", "ALL BOXES apre e chiude anche senza la carta")
run.release()

-- ------- a finger on the cart's own screen scrolls, and letting go is no tap
do
  local R = require("src.mods.Runtime")
  run = load({ fullscreen = false })
  BoxStorageUI = require("src.ui.game3.box_storage_ui")
  BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil
  local Display = require("src.core.game3.display")
  local Viewport = require("src.render.GameViewport")
  local w, h = Viewport.dimensions()
  local sc, ox, oy, _, _, sy = Display.fit(w, h)
  local function ev(fx, fy, phase)
    return { phase = phase, id = 1, insideGame = true,
             gameX = ox + fx * sc, gameY = oy + fy * (sy or sc) }
  end
  local function send(fx, fy, phase) return R.call("input.pointer", function() return false end, {}, ev(fx, fy, phase)) end
  local seen = {}
  local below = BoxStorageUI.handleInput
  BoxStorageUI.handleInput = function(input)
    for _, k in ipairs({ "l", "r", "up", "down", "a" }) do
      if input:wasPressed(k) then seen[#seen + 1] = k end
    end
  end
  BoxStorageUI.mode = "browse"
  local Audio = require("src.core.game3.audio")
  local realSe, sounds = Audio.playSe, 0
  Audio.playSe = function() sounds = sounds + 1 end
  local belowSilent = BoxStorageUI.handleInput
  BoxStorageUI.handleInput = function(input)
    Audio.playSe(5) -- the cart's box-change sound, as switch_box plays it
    return belowSilent(input)
  end
  send(160, 80, "pressed")
  send(100, 80, "moved")
  T.eq(sounds, 0, "a box changed by a finger makes no sound")
  T.check(Audio.playSe ~= realSe and Audio.playSe ~= nil, "and the sound is back afterwards")
  BoxStorageUI.handleInput = belowSilent
  Audio.playSe = realSe
  T.eq(seen[1], "r", "browse: dragging left is the next box")
  T.check(send(100, 80, "released") == true, "and letting go is taken")
  T.eq(#seen, 1, "without an A on what was under the finger")
  seen = {}
  BoxStorageUI.mode = "other"
  send(120, 100, "pressed")
  send(120, 70, "moved")
  T.eq(seen[1], "down", "a menu: dragging up is DOWN")
  send(120, 70, "released")
  BoxStorageUI.handleInput = below
  BoxStorageUI.mode = "browse"
  run.release()
end

-- ------- a finger lifted after ALL BOXES closed is gone: left registered, it
-- would make every later tap the second finger of a pinch
do
  local R = require("src.mods.Runtime")
  run = load()
  BoxStorageUI = require("src.ui.game3.box_storage_ui")
  BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil
  BoxStorageUI.mode = "browse"
  storage.currentBox = 1
  local w, h = require("src.render.GameViewport").dimensions()
  local function finger(id, phase, x, y)
    R.call("input.pointer", function() return false end, {},
      { phase = phase, id = id, insideGame = true, gameX = x, gameY = y })
  end
  openAll()
  finger("first", "pressed", 1, 1)
  press("b")                 -- the view closes under the finger
  finger("first", "released", 1, 1)
  openAll()
  -- CLOSE BOX is at the bottom, right of the middle: tapped, the view closes
  for x = math.floor(w / 2), w - 1, 8 do
    finger("second", "pressed", x, h - 50)
    finger("second", "released", x, h - 50)
  end
  local taken = false
  for i = 1, 30 do boxes[1].mons[i] = boxes[1].mons[i] or { tag = "g" .. i } end
  press("a")
  for i = 1, 30 do if not boxes[1].mons[i] then taken = true end end
  T.check(not taken, "CLOSE BOX still answers a tap: the A is the cart's again")
  run.release()
end

-- ------- the Gen 1/2 options on Gen 3
local Runtime = require("src.mods.Runtime")
local function startItems()
  local noop = function() end
  local items = { { id = "pokemon", label = "POKEMON", onSelect = noop },
                  { id = "exit", label = "EXIT", onSelect = noop } }
  return Runtime.call("ui.start_menu.items", function(_, it) return it end, { session = session }, items)
end

-- defaults: OPEN FROM START+PC puts BOXES after POKEMON
run = load()
local items = startItems()
T.eq(items[2] and items[2].label, "BOXES", "OPEN FROM START+PC: BOXES nel menu START dopo POKEMON")
run.release()

-- OPEN FROM PC, BOX HEALS on, FULL SCREEN off
run = load({ access = "pc", heal = true, fullscreen = false })
items = startItems()
T.eq(#items, 2, "OPEN FROM PC: nessuna voce BOXES nel menu START")
BoxStorageUI = require("src.ui.game3.box_storage_ui")
BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil
local hurt = { hp = 1, maxHp = 20, status = 8, moves = {} }
storage.boxes[3].mons[4] = hurt
pcall(BoxStorageUI.close)
T.eq(hurt.hp, 20, "BOX HEALS: chiudere il PC rimette gli HP al massimo")
T.eq(hurt.status, nil, "BOX HEALS: e toglie lo stato")
BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI.mode = true, session, "browse"
local kept = { tag = "kept" }
storage.boxes[1].mons[1] = kept
press("select"); press("a")
-- with the view closed, A is the cart's own: the Pokemon is still in its
-- slot or in the cart's hand, never in the view's
T.check(storage.boxes[1].mons[1] == kept or BoxStorageUI.holdingMon == kept,
  "FULL SCREEN spento: SELECT non apre ALL BOXES (la A resta del gioco)")
run.release()

-- a Pokemon in ALL BOXES' hand blocks saving, and a return to the title drops
-- it instead of putting it in the next save
run = load()
BoxStorageUI = require("src.ui.game3.box_storage_ui")
BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI._presentation = true, session, nil
BoxStorageUI.mode, storage.currentBox = "browse", 1
storage.boxes[1].mons[1] = kept
openAll()
T.check(not BoxStorageUI.hasPendingMon(), "ALL BOXES a mano vuota non blocca il salvataggio")
press("a")
T.eq(storage.boxes[1].mons[1], nil, "il Pokemon e' in mano")
T.check(BoxStorageUI.hasPendingMon(), "con un Pokemon in mano il gioco non salva")
BoxStorageUI.reset()
local nextSession = { version = "emerald" }
local nextStorage = Storage.ensure(nextSession)
BoxStorageUI.open, BoxStorageUI._session, BoxStorageUI.mode = true, nextSession, "browse"
press("b")
local copies = #(nextSession.party or {})
for _, b in ipairs(nextStorage.boxes) do
  for slot = 1, Storage.IN_BOX_COUNT do if b.mons[slot] then copies = copies + 1 end end
end
T.eq(copies, 0, "dopo il titolo non finisce nel salvataggio successivo")
run.release()

T.finish("gen3_wallpapers")
