-- PARTY PRESETS: what is kept of a party, and finding its Pokemon again. Every
-- generation's own file moves them.
return function(mod)
  local SLOTS = 6

  -- { ["1"] = { ids = { ... }, name = ... } }; string keys, like boxNames, survive
  -- a converter
  local function all()
    local kept = mod.save:get("presets")
    return type(kept) == "table" and kept or {}
  end
  local function keep(slot, preset)
    local copy = {}
    for key, value in pairs(all()) do copy[key] = value end
    copy[tostring(slot)] = preset
    mod.save:set("presets", copy)
  end

  -- mon.gen3BoxId, saved on the Pokemon as its marks are: it holds through a
  -- move, a level and an evolution, where species, level and slot do not, and two
  -- of a kind never share one.
  local function save(slot, party, name, eachMon)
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
    keep(slot, { ids = ids, name = name })
  end

  -- { mon, where, i } in the preset's order, and how many are nowhere
  local function locate(slot, eachMon)
    local at, found, missing = {}, {}, 0
    eachMon(function(mon, where, i)
      local id = mon.gen3BoxId
      if id and not at[id] then at[id] = { mon = mon, where = where, i = i } end
    end)
    for i, id in ipairs(all()[tostring(slot)].ids) do
      found[i] = at[id]
      if not at[id] then missing = missing + 1 end
    end
    return found, missing
  end

  return { SLOTS = SLOTS, get = function(slot) return all()[tostring(slot)] end,
           keep = keep, save = save, locate = locate }
end
