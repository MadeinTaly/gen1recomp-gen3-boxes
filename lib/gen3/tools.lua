-- BOX TOOLS: MOVE MANY, PARTY PRESETS and LIVING DEX, what they do to storage.
-- Each works on a copy and writes it at the end, so a refusal has moved nothing;
-- what a function returns is the line to show.
return function(mod, lib)
  local Mail = require("src.core.game3.mail")
  local Pokemon = require("src.core.game3.pokemon")
  local Storage = require("src.core.game3.storage")
  local presets = lib("party_presets")
  local BOXES, SLOTS = Storage.TOTAL_BOXES_COUNT, Storage.IN_BOX_COUNT

  local function copyOf(storage)
    local out = {}
    for b = 1, BOXES do
      out[b] = {}
      for slot = 1, SLOTS do out[b][slot] = storage.boxes[b].mons[slot] end
    end
    return out
  end
  local function write(storage, layout)
    for b = 1, BOXES do
      for slot = 1, SLOTS do storage.boxes[b].mons[slot] = layout[b][slot] end
    end
  end
  local function eachMon(session, visit)
    for i, mon in ipairs(session.party or {}) do visit(mon, "party", i) end
    local storage = Storage.ensure(session)
    for b = 1, BOXES do
      for slot = 1, SLOTS do
        local mon = storage.boxes[b].mons[slot]
        if mon then visit(mon, b, slot) end
      end
    end
  end

  -- ------- MOVE MANY: `ticks` is a set of box * 100 + slot
  local function moveMany(session, ticks, target)
    local storage, picked = Storage.ensure(session), {}
    for key in pairs(ticks) do
      local b, slot = math.floor(key / 100), key % 100
      if b ~= target and storage.boxes[b].mons[slot] then picked[#picked + 1] = key end
    end
    if #picked == 0 then return "TICK SOME, THEN GO TO ANOTHER BOX", false end
    if Storage.countBoxMons(storage, target) + #picked > SLOTS then
      return ("BOX %d HAS NO ROOM FOR %d"):format(target, #picked), false
    end
    table.sort(picked)
    local layout, free = copyOf(storage), 1
    for _, key in ipairs(picked) do
      local b, slot = math.floor(key / 100), key % 100
      while layout[target][free] do free = free + 1 end
      layout[target][free], layout[b][slot] = layout[b][slot], nil
    end
    write(storage, layout)
    return ("MOVED %d TO BOX %d"):format(#picked, target), true
  end

  -- ------- PARTY PRESETS
  local function savePreset(session, slot)
    local party = session.party or {}
    if #party == 0 then return "NO PARTY TO SAVE." end
    presets.save(slot, party, Pokemon.displayMonName(party[1]),
      function(visit) eachMon(session, visit) end)
    return ("PRESET %d SAVED."):format(slot)
  end

  local function recall(session, slot)
    local located, missing = presets.locate(slot, function(visit) eachMon(session, visit) end)
    if missing > 0 then return ("%d NOT FOUND."):format(missing) end
    local storage = Storage.ensure(session)
    local layout, party, staying, freed, able = copyOf(storage), {}, {}, {}, false
    for i, found in ipairs(located) do
      party[i] = found.mon
      able = able or (not Pokemon.isEgg(found.mon) and (tonumber(found.mon.hp) or 0) > 0)
      if found.where == "party" then staying[found.mon] = true
      else
        layout[found.where][found.i] = nil
        freed[#freed + 1] = found
      end
    end
    if not able then return "NONE CAN FIGHT." end

    -- who leaves takes the place of who arrives, then the first free slot from
    -- the current box on
    local leaving, taken = {}, 0
    for _, mon in ipairs(session.party) do
      if not staying[mon] then
        if Mail.isMailItem(mon.heldItem or mon.item) then return "REMOVE THE MAIL." end
        leaving[#leaving + 1] = mon
      end
    end
    local function place(mon)
      taken = taken + 1
      if freed[taken] then
        layout[freed[taken].where][freed[taken].i] = mon
        return true
      end
      for off = 0, BOXES - 1 do
        local box = layout[((storage.currentBox or 1) - 1 + off) % BOXES + 1]
        for at = 1, SLOTS do
          if not box[at] then box[at] = mon; return true end
        end
      end
      return false
    end
    for _, mon in ipairs(leaving) do
      if not place(mon) then return "NO ROOM ANYWHERE." end
    end

    write(storage, layout)
    for i = 1, math.max(#session.party, #party) do session.party[i] = party[i] end
    -- the cart heals whatever enters a box
    for _, mon in ipairs(leaving) do Storage.fullHealMon(mon, session) end
    return ("PRESET %d IS HERE."):format(slot)
  end

  -- ------- LIVING DEX
  --
  -- Each species on the slot of its National number, empty where there is none:
  -- only these boxes can hold a gap, Gen 1's and Gold's close up. The spare
  -- ones follow the last number owned; an egg is one of them, or its slot would
  -- say what hatches.
  local undo

  local function livingDex(session)
    local storage = Storage.ensure(session)
    local first, spares, last, total = {}, {}, 0, 0
    eachMon(session, function(mon, where)
      if where == "party" then return end
      total = total + 1
      local number = not Pokemon.isEgg(mon) and Pokemon.national(Pokemon.speciesOf(mon)) or nil
      if number and number <= BOXES * SLOTS and not first[number] then
        first[number], last = mon, math.max(last, number)
      else
        spares[#spares + 1] = { mon = mon, number = number or math.huge, order = total }
      end
    end)
    local over = last + #spares - BOXES * SLOTS
    if over > 0 then return ("%d TOO MANY TO FIT."):format(over) end
    table.sort(spares, function(a, b)
      if a.number ~= b.number then return a.number < b.number end
      return a.order < b.order
    end)
    local layout = {}
    for b = 1, BOXES do layout[b] = {} end
    local function put(at, mon) layout[math.floor((at - 1) / SLOTS) + 1][(at - 1) % SLOTS + 1] = mon end
    for number, mon in pairs(first) do put(number, mon) end
    for i, spare in ipairs(spares) do put(last + i, spare.mon) end
    undo = { storage = storage, layout = copyOf(storage) }
    write(storage, layout)
    return "BOXES IN ORDER."
  end

  local function canUndo(session) return undo ~= nil and undo.storage == Storage.ensure(session) end

  -- Only while the boxes hold exactly who they held: putting back an old layout
  -- would double who left since and drop who came.
  local function undoLiving(session)
    if not canUndo(session) then return "CAN'T UNDO NOW." end
    local before, same = {}, true
    for b = 1, BOXES do for slot = 1, SLOTS do
      local mon = undo.layout[b][slot]
      if mon then before[mon] = true end
    end end
    eachMon(session, function(mon, where)
      if where == "party" then return end
      if not before[mon] then same = false end
      before[mon] = nil
    end)
    if not same or next(before) then return "CAN'T UNDO NOW." end
    write(undo.storage, undo.layout)
    undo = nil
    return "UNDONE."
  end

  return { presets = presets, moveMany = moveMany, savePreset = savePreset, recall = recall,
           livingDex = livingDex, canUndo = canUndo, undoLiving = undoLiving }
end
