-- SORT with UNDO, and FIND
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Strings = require("src.core.Strings")
  local COLS = lib("gen12/layout").COLS
  local storage = lib("gen12/storage")
  local boxList, defOf = storage.boxList, storage.defOf
  local nameOf = storage.nameOf
  local getMark = lib("gen12/marks").getMark

  return function(game, self, parts)
    local focusBox, index, say = parts.focusBox, parts.index, parts.say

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

    -- Puts the current box in this order. MOVE MANY ticks are slot numbers, so
    -- they have to follow their Pokemon or START would move the wrong ones.
    local function reorder(set, mons)
      local ours = self.manyBox == game.save.currentBox
      local ticked = {}
      if ours then
        for i in pairs(self.many) do
          if set[i] then ticked[set[i]] = true end
        end
        self.many = {}
      end
      for i, mon in ipairs(mons) do
        set[i] = mon
        if ticked[mon] then self.many[i] = true end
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
      reorder(set, sorted)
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
      reorder(set, snap.mons)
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

    -- Eggs are left out: a count that includes one gives its species away (#8).
    local function speciesCounts(boxes)
      local counts = {}
      for boxNum = 1, Boxes.COUNT do
        for idx = 1, Boxes.CAPACITY do
          local mon = boxes[boxNum][idx]
          if mon and mon.species and not mon.isEgg then
            counts[mon.species] = (counts[mon.species] or 0) + 1
          end
        end
      end
      return counts
    end

    local function matchesQuery(mon, query, counts)
      -- By its species an egg must not match (#8); by name it still does.
      if mon.isEgg and query.kind ~= "mark" then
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
      elseif query.kind == "duplicate" then
        return (counts[mon.species] or 0) > 1
      end
      return false
    end

    -- The cursor's own cell is checked last, so a lone match under it is found.
    local function findNext(query)
      local boxes = Boxes.ensure(game.save)
      local total = Boxes.COUNT * Boxes.CAPACITY
      local start = slotOf(game.save.currentBox, index())
      local counts = query.kind == "duplicate" and speciesCounts(boxes)
      self.header = false
      for step = 1, total do
        local g = ((start - 1 + step) % total) + 1
        local boxNum, idx = slotAt(g)
        local mon = boxes[boxNum][idx]
        if mon and matchesQuery(mon, query, counts) then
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

    parts.sortBox = sortBox
    parts.snapshotForUndo = snapshotForUndo
    parts.undoSort = undoSort
    parts.findNext = findNext
    parts.runFind = runFind
  end
end
