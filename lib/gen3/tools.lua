-- BOX TOOLS: MOVE MANY and PARTY PRESETS, what they do to storage.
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

  return { presets = presets, moveMany = moveMany, savePreset = savePreset, recall = recall }
end
