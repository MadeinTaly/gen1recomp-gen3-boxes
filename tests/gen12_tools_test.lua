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

T.finish("gen12_tools")
