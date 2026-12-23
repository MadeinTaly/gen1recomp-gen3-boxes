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

-- ------- PARTY PRESETS: called back whole or not at all, and nobody lost
--
-- Every Pokemon of the save, once each. Two saves hold the same ones when the
-- two texts match; a hole in a box or a party would be a nil the engine trips on.
local function census(save)
  local seen, order, whole = {}, {}, true
  local function count(list, max)
    local n = 0
    for i in pairs(list) do n = math.max(n, i) end
    if n ~= #list or n > max then whole = false end
    for _, m in ipairs(list) do
      if seen[m] then whole = false end
      seen[m] = true
      order[#order + 1] = tostring(m)
    end
  end
  count(save.party, 6)
  for _, box in ipairs(save.boxes) do count(box, 20) end
  table.sort(order)
  return table.concat(order, ","), whole
end
local function names(list)
  local out = {}
  for i, m in ipairs(list) do out[i] = m.nickname or m.species end
  return table.concat(out, ",")
end
local function fill(n, tag)
  local out = {}
  for i = 1, n do out[i] = mon("FIXMON_A", i, { nickname = tag .. i }) end
  return out
end

onEachBoot(function(boot)
  local gold, name = boot.generation == 2, boot.name
  boot.options.presets = true
  local function named(tag, fields)
    fields = fields or {}
    fields.nickname = tag
    return mon("FIXMON_B", 10, fields)
  end
  local a, b, c = named("A"), named("B"), named("C")
  local game = boot.game({ fill(3, "x"), fill(20, "y") }, { a, b, c })
  local save, screen = game.save, game.screen
  local all = census(save)
  local function check(what)
    local now, whole = census(save)
    T.eq(now, all, name .. ": " .. what .. ": the same Pokemon as before")
    T.check(whole, name .. ": " .. what .. ": no holes, no doubles, no overflow")
  end

  T.check(game.menu("PARTY PRESETS", "1 ---"), name .. ": an empty preset saves the party")
  T.eq(names(save.party), "A,B,C", name .. ": saving moves nobody")

  -- the team is broken up, moved about, levelled and evolved
  save.party = { save.boxes[1][1], save.boxes[1][2] }
  save.boxes[1] = { save.boxes[1][3], c }
  save.boxes[5] = { a }
  save.boxes[2][20], save.boxes[7][1] = b, save.boxes[2][20]
  a.level, a.species = 50, "FIXMON_C"
  check("the set-up")
  T.check(game.menu("PARTY PRESETS", "1 A", "RECALL"), name .. ": RECALL")
  T.eq(names(save.party), "A,B,C", name .. ": the party is back in its order, grown and evolved")
  check("RECALL")
  T.check(save.party[1].stats ~= nil or not boot.data.pokemon.FIXMON_C.baseStats,
    name .. ": who comes out of a box has its stats")
  T.eq(#game.stack.states, 0, name .. ": and the menus are closed")

  -- one of them is gone
  local kept = table.remove(save.party, 2)
  local before = names(save.party)
  game.menu("PARTY PRESETS", "1 A", "RECALL")
  T.eq(names(save.party), before, name .. ": one missing, nobody moves")
  T.eq(screen.notice, "1 NOT FOUND.", name .. ": and it says so")
  table.insert(save.party, 2, kept)

  -- a Pokemon in hand is in no list: refuse rather than call it missing
  screen.held = { mon = table.remove(save.party, 3), from = "party" }
  game.menu("PARTY PRESETS", "1 A", "RECALL")
  T.eq(names(save.party), "A,B", name .. ": nothing moves with one in hand")
  save.party[3], screen.held = screen.held.mon, nil

  -- none able to fight would be a party the next step blacks out
  save.boxes[8], save.party = { a, b, c }, { save.boxes[8][1] or save.boxes[7][1] }
  save.boxes[7] = {}
  all = census(save)
  a.hp, b.hp, c.hp = 0, 0, 0
  before = names(save.party)
  game.menu("PARTY PRESETS", "1 A", "RECALL")
  T.eq(names(save.party), before, name .. ": a party that cannot fight is refused")
  T.eq(#save.party, 1, name .. ": and the party of one is not emptied")
  a.hp = 5
  game.menu("PARTY PRESETS", "1 A", "RECALL")
  T.eq(names(save.party), "A,B,C", name .. ": from a party of one")
  check("from a party of one")

  -- cancelled half way
  local was = snapshot(save.party) .. census(save)
  game.menu("PARTY PRESETS", "1 A")
  game.press("b"); game.press("b"); game.press("b")
  T.eq(snapshot(save.party) .. census(save), was, name .. ": B out of the menus changes nothing")

  -- everything full: a smaller party has nowhere to send the others
  save.party = { a }
  save.boxes[8] = { b, c }
  game.menu("PARTY PRESETS", "2 ---")
  save.party = { a, b, c }
  for i = 1, boot.count do save.boxes[i] = fill(20, "f" .. i .. "_") end
  all = census(save)
  game.menu("PARTY PRESETS", "2 A", "RECALL")
  T.eq(names(save.party), "A,B,C", name .. ": no room for all, nobody moves")
  T.eq(screen.notice, "NO ROOM ANYWHERE!", name .. ": and it says so")
  check("no room")
  table.remove(save.boxes[boot.count]); table.remove(save.boxes[3])
  all = census(save)
  game.menu("PARTY PRESETS", "2 A", "RECALL")
  T.eq(names(save.party), "A", name .. ": with two places it fits")
  check("the last two places")
  -- full boxes still swap one for one
  game.menu("PARTY PRESETS", "1 A", "RECALL")
  T.eq(names(save.party), "A,B,C", name .. ": and back, out of full boxes")
  check("out of full boxes")

  T.check(game.menu("PARTY PRESETS", "2 A", "DELETE") and boot.store.presets["2"] == nil
    and boot.store.presets["1"] ~= nil, name .. ": DELETE forgets that one")
  check("DELETE")

  -- off: the row goes, what was saved stays
  boot.options.presets = nil
  T.check(not game.menu("PARTY PRESETS"), name .. ": off by default, no row")
  T.check(boot.store.presets["1"] ~= nil, name .. ": and the presets wait in the save")
  boot.options.presets = true

  -- any party to any other, two hundred times
  math.randomseed(7)
  local roll = boot.game({}, {})
  local pool = fill(60, "p")
  for i, m in ipairs(pool) do
    if i <= 4 then roll.save.party[i] = m
    else local box = roll.save.boxes[i % 4 + 1]; box[#box + 1] = m end
  end
  save, all = roll.save, census(roll.save)
  boot.store.presets = nil
  local bad
  for turn = 1, 200 do
    local slot = turn % 6 + 1
    local party = save.party
    -- shuffle a few between party and boxes by hand, then save or recall
    for _ = 1, 3 do
      local box = save.boxes[math.random(1, 5)]
      if #box > 0 then
        local i, j = math.random(#party), math.random(#box)
        party[i], box[j] = box[j], party[i]
      end
    end
    if #party > 1 and math.random() < 0.4 then
      local box = save.boxes[math.random(5, 9)]
      if #box < 20 then box[#box + 1] = table.remove(party) end
    end
    local preset = boot.store.presets and boot.store.presets[tostring(slot)]
    if preset and math.random() < 0.7 then
      roll.menu("PARTY PRESETS", slot .. " " .. preset.name, "RECALL")
      for i, id in ipairs(preset.ids) do if party[i].gen3BoxId ~= id then bad = "wrong party at " .. turn end end
      if #party ~= #preset.ids then bad = "wrong size at " .. turn end
    else
      roll.menu("PARTY PRESETS", slot .. " " .. (preset and preset.name or "---"), preset and "SAVE OVER IT")
    end
    local now, whole = census(save)
    if now ~= all or not whole then bad = "lost or doubled at " .. turn; break end
  end
  T.eq(bad, nil, name .. ": two hundred random saves and recalls")

  if gold then
    local m1, m2, e = named("M1", { item = "FLOWER_MAIL" }), named("M2"), egg("FIXMON_C")
    local g = boot.game({ { e } }, { m2, m1 })
    save, all = g.save, census(g.save)
    save.mail = { party = { [2] = { message = "from M1" } } }
    boot.store.presets = nil
    g.menu("PARTY PRESETS", "1 ---")
    save.party[1], save.party[2] = m1, m2
    save.mail.party = { { message = "from M1" } }
    g.menu("PARTY PRESETS", "1 M2", "RECALL")
    T.eq(names(save.party), "M2,M1", "Gold: a reordered party")
    T.check(save.mail.party[1] == nil and save.mail.party[2].message == "from M1",
      "Gold: the letter stays with the one that carries it")
    -- a preset with the egg and without the MAIL carrier
    save.party = { m2, e }
    save.boxes[1] = { m1 }
    save.mail.party = {}
    g.menu("PARTY PRESETS", "2 ---")
    save.party, save.boxes[1] = { m2, m1 }, { e }
    save.mail.party = { [2] = { message = "from M1" } }
    g.menu("PARTY PRESETS", "2 M2", "RECALL")
    T.eq(names(save.party), "M2,M1", "Gold: a MAIL carrier cannot be boxed, nobody moves")
    T.eq(g.screen.notice, "Remove MAIL.", "Gold: and it says so")
    T.eq(save.mail.party[2].message, "from M1", "Gold: with the letter still there")
    m1.item, save.mail.party[2] = nil, nil
    g.menu("PARTY PRESETS", "2 M2", "RECALL")
    T.check(save.party[2] == e and save.boxes[1][1] == m1, "Gold: without MAIL the egg comes back")
    check("MAIL and the egg")
    -- the egg alone cannot fight
    save.party, save.boxes[1] = { e }, { m1, m2 }
    g.menu("PARTY PRESETS", "3 ---")
    save.party, save.boxes[1] = { m1, m2 }, { e }
    g.menu("PARTY PRESETS", "3 EGG", "RECALL")
    T.eq(names(save.party), "M1,M2", "Gold: a party of one egg is refused")
    check("the egg alone")
  end
end)

T.finish("gen12_tools")
