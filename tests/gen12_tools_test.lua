-- The BOX MENU's own tools, on a Gen 1 boot and on a Gold one.
-- Run from the engine root: luajit mods/gen3_box/tests/gen12_tools_test.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local T = require("tests.modkit")
local Data = require("src.core.Data")
Data:load()
local DIR = os.getenv("GEN3_BOX_DIR") or "mods/gen3_box"

local function mon(species, level, fields)
  local out = { species = species, level = level, hp = 20,
                dvs = { attack = 9, defense = 8, speed = 7, special = 6 } }
  for key, value in pairs(fields or {}) do out[key] = value end
  return out
end
local function egg(species) return mon(species, 5, { isEgg = true, hp = 0 }) end

-- run(boot): boot.game(boxes, party) is a save in play, boot.options and
-- boot.store what the mod reads, boot.count and boot.name the generation's.
local function onEachBoot(run)
  for generation = 1, 2 do
    local D = T.fixtures.fresh()
    setmetatable(D, { __index = function(_, k)
      local v = Data[k]; if type(v) == "function" then return v end; return nil
    end })
    local loaded = T.sdk.loadMod(DIR, { data = D, generation = generation })
    local name = generation == 1 and "Gen 1" or "Gold"
    T.eq(#loaded.errors, 0, name .. " loads clean (" .. tostring(loaded.errors[1]) .. ")")
    local options, store = { fullscreen = false, touch = false }, { newsSeen = "99999.0.0" }
    loaded.loader.modOptions = { gen3_box = options }
    loaded.loader.modSave = { gen3_box = store }
    local boot = { name = name, generation = generation, data = D, options = options, store = store,
                   loader = loaded.loader, count = generation == 1 and 12 or 14 }
    function boot.game(boxes, party)
      local pressed, states = {}, {}
      local game = { data = D, save = { generation = generation, boxes = {}, currentBox = 1, party = party or {} } }
      for i = 1, boot.count do game.save.boxes[i] = boxes and boxes[i] or {} end
      game.stack = { states = states,
        push = function(_, state) states[#states + 1] = state end,
        pop = function() return table.remove(states) end,
        top = function() return states[#states] end }
      game.input = { wasPressed = function(_, key) return pressed[key] end }
      game.screen = D.screens.Gen3Box.new(game)
      -- one press, given to whatever is on top
      function game.press(key)
        pressed = { [key] = true };
        (states[#states] or game.screen):update()
        pressed = {}
      end
      -- the BOX MENU, then a row of each list that opens
      function game.menu(...)
        game.screen.header, game.screen.mode = true, "box"
        game.press("a")
        for _, label in ipairs({ ... }) do
          local list, found = states[#states], false
          for i, item in ipairs(list.items) do
            if item.label == label then list.index, found = i, true end
          end
          if not found then return false end
          game.press("a")
        end
        return true
      end
      return game
    end
    run(boot)
    loaded.release()
  end
end

-- ------- BOX INFO: counts, with an egg as a slot and nothing more
onEachBoot(function(boot)
  local function info(box)
    local game = boot.game({ box, nil, nil, { mon("FIXMON_C", 90) } })
    T.check(game.menu("BOX INFO"), boot.name .. ": BOX INFO opens")
    local out = {}
    for i, item in ipairs(game.stack:top().items) do out[i] = item.label .. " " .. item.right end
    return table.concat(out, "|"), game
  end
  local all = boot.count * 20
  local text, game = info({ mon("FIXMON_A", 10), mon("FIXMON_B", 21), mon("FIXMON_A", 40), egg("FIXMON_C") })
  T.eq(text, "IN THIS BOX 4/20|IN ALL 5/" .. all .. "|SPECIES 2|LOWEST LV 10|AVERAGE LV 24|HIGHEST LV 40",
    boot.name .. ": slots, species and levels, the egg only among the slots")
  game.press("a")
  T.eq(#game.stack.states, 0, boot.name .. ": A closes it, back on the grid")
  local none = "|SPECIES 0|LOWEST LV --|AVERAGE LV --|HIGHEST LV --"
  T.eq((info({})), "IN THIS BOX 0/20|IN ALL 1/" .. all .. none, boot.name .. ": an empty box has no levels")
  T.eq((info({ egg("FIXMON_C") })), "IN THIS BOX 1/20|IN ALL 2/" .. all .. none,
    boot.name .. ": nor has a box with one egg")
end)

-- ------- COMPARE: two Pokemon, read and left alone
local function snapshot(value, seen)
  if type(value) ~= "table" then return tostring(value) end
  local keys, out = {}, {}
  for key in pairs(value) do keys[#keys + 1] = tostring(key) .. "\0" .. type(key) end
  table.sort(keys)
  for _, tagged in ipairs(keys) do
    local key = tagged:match("^(.-)%z")
    out[#out + 1] = key .. "=" .. snapshot(value[tonumber(key)] or value[key])
  end
  return "{" .. table.concat(out, ",") .. "}"
end

onEachBoot(function(boot)
  local gold = boot.generation == 2
  for _, def in pairs(boot.data.pokemon) do
    if def.baseStats then
      def.baseStats.specialAttack, def.baseStats.specialDefense = def.baseStats.special, 40
    end
  end
  local ready = { hp = 99, attack = 11, defense = 12, speed = 13, special = 14,
                  specialAttack = 15, specialDefense = 16 }
  local first = mon("FIXMON_A", 30, { nickname = "LEFTY", stats = ready })
  local bare = mon("FIXMON_B", 41, { nickname = "RIGHTY" })
  local game = boot.game({ { first }, { bare, egg("FIXMON_C") } })
  local screen, before = game.screen, snapshot(game.save)

  local function text(pair)
    local out = {}
    for i, row in ipairs(screen.compareRows(pair[1], pair[2])) do out[i] = table.concat(row, " ") end
    return out
  end

  T.check(game.menu("COMPARE"), boot.name .. ": COMPARE starts from the BOX MENU")
  game.press("a")
  T.eq(#screen.compare, 1, boot.name .. ": A picks the first")
  game.press("a")
  T.eq(#screen.compare, 1, boot.name .. ": the same one twice is no pair")
  game.save.currentBox = 2
  game.press("a")
  T.check(screen.compare[1] == first and screen.compare[2] == bare, boot.name .. ": the second, from another box")

  local rows = text(screen.compare)
  T.eq(rows[1], "LEFTY  RIGHTY", boot.name .. ": side by side by name")
  T.eq(rows[2], "30 LV 41", boot.name .. ": level")
  local typesA, typesB = boot.data.pokemon.FIXMON_A.types, boot.data.pokemon.FIXMON_B.types
  T.eq(rows[3], typesA[1] .. "  " .. typesB[1], boot.name .. ": first type")
  T.check(rows[5]:match("^99 HP %d+$"), boot.name .. ": HP, worked out for the boxed one (" .. rows[5] .. ")")
  T.check(rows[6]:match("^11 ATK %d+$"), boot.name .. ": attack")
  T.eq(#rows, gold and 10 or 9, boot.name .. ": every stat of the generation")
  if gold then
    T.check(rows[9]:match("^15 SP.A %d+$") and rows[10]:match("^16 SP.D %d+$"), "Gold: the two specials")
  else
    T.check(rows[9]:match("^14 SPC %d+$"), "Gen 1: the one special")
  end

  -- it is on screen, inside its page
  local Font = require("src.render.Font")
  local drawn, realDraw = {}, Font.draw
  Font.draw = function(line, x, y)
    drawn[#drawn + 1] = { line, x, y }
    return realDraw(line, x, y)
  end
  screen:draw()
  Font.draw = realDraw
  local seen, inside = {}, true
  for _, d in ipairs(drawn) do seen[d[1]] = d end
  T.check(seen.LEFTY and seen.RIGHTY and seen.LEFTY[3] == seen.RIGHTY[3] and seen.LEFTY[2] < seen.RIGHTY[2],
    boot.name .. ": drawn on one line, left and right")
  for _, d in ipairs(drawn) do if d[2] + Font.width(d[1]) > 160 or d[3] > 136 then inside = false end end
  T.check(inside, boot.name .. ": nothing runs off a 160x144 screen")

  game.press("down")
  T.eq(screen.row, 0, boot.name .. ": the page owns the keys")
  game.press("b")
  T.eq(screen.compare, nil, boot.name .. ": B closes it and ends COMPARE")
  game.save.currentBox = 1
  T.eq(snapshot(game.save), before, boot.name .. ": and the save is as it was")

  -- an egg gives nothing away
  local hidden = table.concat(text({ first, egg("FIXMON_C") }), "|")
  T.check(hidden:find("EGG", 1, true) and not hidden:find("FIXMON", 1, true)
    and not hidden:find(boot.data.pokemon.FIXMON_C.types[1], 1, true), boot.name .. ": an egg is only an egg")
  for i, row in ipairs(screen.compareRows(first, egg("FIXMON_C"))) do
    if i > 1 then T.eq(row[3], "--", boot.name .. ": egg, line " .. i) end
  end

  -- half way: B leaves the mode, not the screen
  game.menu("COMPARE")
  game.press("a"); game.press("b")
  T.eq(screen.compare, nil, boot.name .. ": B after the first pick ends COMPARE")
end)

T.finish("gen12_tools")
