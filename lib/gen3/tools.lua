-- BOX TOOLS: MOVE MANY, what it does to storage.
-- It works on a copy and writes it at the end, so a refusal has moved nothing;
-- what it returns first is the line to show.
return function(mod, lib)
  local Storage = require("src.core.game3.storage")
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

  return { moveMany = moveMany }
end
