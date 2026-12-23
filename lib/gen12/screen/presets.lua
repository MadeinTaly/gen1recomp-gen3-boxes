-- PARTY PRESETS: a party kept by name and called back from the boxes
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Strings = require("src.core.Strings")
  local isGen2 = lib("gen12/settings").isGen2
  local nameOf = lib("gen12/storage").nameOf
  local gen2_mons = lib("gen12/gen2_mons")
  local gen2Mail, monHoldsMail = gen2_mons.gen2Mail, gen2_mons.monHoldsMail

  local SLOTS = 6

  return function(game, self, parts)
    local say = parts.say

    -- { [slot] = { ids = { ... }, name = ... } }; string keys, like boxNames,
    -- survive a converter
    local function presets()
      local kept = mod.save:get("presets")
      return type(kept) == "table" and kept or {}
    end
    local function keep(slot, preset)
      local all = {}
      for key, value in pairs(presets()) do all[key] = value end
      all[tostring(slot)] = preset
      mod.save:set("presets", all)
    end

    local function eachMon(visit)
      for i, mon in ipairs(game.save.party) do visit(mon, "party", i) end
      for b, box in ipairs(Boxes.ensure(game.save)) do
        for i, mon in ipairs(box) do visit(mon, b, i) end
      end
    end

    -- mon.gen3BoxId, saved on the Pokemon as its marks are: it holds through a
    -- move, a level and an evolution, where species, level and slot do not, and
    -- two of a kind never share one.
    local function stamp(party)
      local top, owner = tonumber(mod.save:get("lastId")) or 0, {}
      eachMon(function(mon)
        local id = mon.gen3BoxId
        if id then
          top = math.max(top, id)
          owner[id] = owner[id] and "two" or mon
        end
      end)
      local ids = {}
      for i, mon in ipairs(party) do
        if not mon.gen3BoxId or owner[mon.gen3BoxId] == "two" then
          top = top + 1
          mon.gen3BoxId = top
        end
        ids[i] = mon.gen3BoxId
      end
      mod.save:set("lastId", top)
      return ids
    end

    local function savePreset(slot)
      local party = game.save.party
      if self.held then return say(Strings("PUT IT DOWN FIRST.")) end
      if #party == 0 then return end
      keep(slot, { ids = stamp(party), name = nameOf(game, party[1]) })
      say(Strings("PRESET %d SAVED.", slot))
    end

    -- Everything is worked out on copies and written at the end, so a refusal
    -- has moved nothing.
    local function recall(slot)
      local save, preset = game.save, presets()[tostring(slot)]
      if not preset then return end
      if self.held then return say(Strings("PUT IT DOWN FIRST.")) end

      local at = {}
      eachMon(function(mon, where, i)
        local id = mon.gen3BoxId
        if id and not at[id] then at[id] = { mon = mon, where = where, i = i } end
      end)
      local party, staying, arrivals, missing = {}, {}, {}, 0
      for i, id in ipairs(preset.ids) do
        local found = at[id]
        if not found then missing = missing + 1
        else
          party[i] = found.mon
          if found.where == "party" then staying[found.mon] = found.i
          else arrivals[#arrivals + 1] = found end
        end
      end
      if missing > 0 then return say(Strings("%d NOT FOUND.", missing)) end

      local able = false
      for _, mon in ipairs(party) do able = able or (not mon.isEgg and (mon.hp or 0) > 0) end
      if not able then return say(Strings("NONE CAN FIGHT.")) end

      local leaving = {}
      for _, mon in ipairs(save.party) do
        if not staying[mon] then
          -- a boxed Pokemon has no slot for its letter
          if isGen2(game) and monHoldsMail(mon) then return say(Strings("Remove MAIL.")) end
          leaving[#leaving + 1] = mon
        end
      end

      local boxes = {}
      for b, box in ipairs(save.boxes) do
        boxes[b] = {}
        for i, mon in ipairs(box) do boxes[b][i] = mon end
      end
      -- who leaves takes the place of who arrives; what is over goes to the end
      -- of the first box with room, from the current one on
      table.sort(arrivals, function(a, b)
        if a.where ~= b.where then return a.where < b.where end
        return a.i > b.i
      end)
      for k, found in ipairs(arrivals) do
        if leaving[k] then boxes[found.where][found.i] = leaving[k]
        else table.remove(boxes[found.where], found.i) end
      end
      for k = #arrivals + 1, #leaving do
        local placed = false
        for off = 0, Boxes.COUNT - 1 do
          local box = boxes[(save.currentBox - 1 + off) % Boxes.COUNT + 1]
          if #box < Boxes.CAPACITY then
            box[#box + 1], placed = leaving[k], true
            break
          end
        end
        if not placed then return say(Strings("NO ROOM ANYWHERE!")) end
      end

      if isGen2(game) then
        local Mail = gen2Mail()
        local letters = Mail and Mail.state(save).party
        if letters then
          local moved = {}
          for i, mon in ipairs(party) do moved[i] = staying[mon] and letters[staying[mon]] end
          for i = 1, Mail.PARTY_LENGTH do letters[i] = moved[i] or nil end
        end
      end
      for b, box in ipairs(boxes) do
        local real = save.boxes[b]
        for i = 1, math.max(#real, #box) do real[i] = box[i] end
      end
      for i = 1, math.max(#save.party, #party) do save.party[i] = party[i] end
      for _, found in ipairs(arrivals) do parts.ensureStats(found.mon) end
      -- ticks are slot numbers, and slots have changed hands
      self.many = {}
      say(Strings("PRESET %d IS HERE.", slot))
    end

    function parts.openPresets(boxMenu)
      local items = {}
      for slot = 1, SLOTS do
        local preset = presets()[tostring(slot)]
        items[slot] = { value = slot, label = ("%d %s"):format(slot, preset and preset.name or "---"),
                        right = preset and tostring(#preset.ids) or Strings("SAVE") }
      end
      parts.pushList("presets", Strings("PARTY PRESETS"), items, function(item, menu)
        local slot = item.value
        if not presets()[tostring(slot)] then
          savePreset(slot)
          return parts.closeAll(menu, boxMenu)
        end
        parts.pushList("preset", item.label, {
          { label = Strings("RECALL"), value = recall },
          { label = Strings("SAVE OVER IT"), value = savePreset },
          { label = Strings("DELETE"), value = function() keep(slot, nil); say(Strings("DELETED.")) end },
        }, function(chosen, sub)
          chosen.value(slot)
          parts.closeAll(sub, menu, boxMenu)
        end)
      end)
    end
  end
end
