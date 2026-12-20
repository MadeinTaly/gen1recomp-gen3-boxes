-- Favourites, and which wallpaper each box wears
return function(mod, lib)
  local wallpapers = lib("gen12/wallpapers")
  local WALLPAPER_BY_ID = wallpapers.WALLPAPER_BY_ID
  local artFor = wallpapers.artFor

  -- ------- favourites
  --
  -- A set under `favePapers`. `favePaper`, a single pair, is the shape an early
  -- beta saved; it is folded in once.
  local function faveList()
    local list = mod.save:get("favePapers")
    if type(list) ~= "table" then
      list = {}
      local old = mod.save:get("favePaper")
      if type(old) == "table" and type(old.id) == "string" then
        list[1] = { id = old.id, art = tonumber(old.art) or 1 }
      end
      mod.save:set("favePapers", list)
    end
    return list
  end

  local function faveIndexOf(id, art)
    for i, f in ipairs(faveList()) do
      if f.id == id and (tonumber(f.art) or 1) == art then return i end
    end
    return nil
  end

  -- true if it is now a favourite, false if removed
  local function toggleFave(id, art)
    local list = faveList()
    local at = faveIndexOf(id, art)
    if at then
      table.remove(list, at)
      mod.save:set("favePapers", list)
      return false
    end
    list[#list + 1] = { id = id, art = art }
    mod.save:set("favePapers", list)
    return true
  end

  -- Drawn per box and held for the session, so a box wearing FAVOURITE does
  -- not reshuffle every frame.
  local faveRoll = {}
  local function favePick(n)
    local list = faveList()
    if #list == 0 then return nil end
    local key = tostring(n or 0)
    local at = faveRoll[key]
    if not at or at > #list then
      at = math.random(#list)
      faveRoll[key] = at
    end
    local f = list[at]
    return f.id, tonumber(f.art) or 1
  end

  -- FAVE is a pointer, so every reader resolves it here
  local function resolvePaper(id, art, n)
    if id == "FAVE" then
      local fid, fart = favePick(n)
      if fid then return fid, fart end
      return "PLAIN", 1
    end
    return id, art
  end

  -- ------- what a box remembers
  --
  -- Up to 1.9.x a bare id string per box, meaning the first artist; now
  -- { id, art }. Both shapes are read.
  local function paperEntry(n)
    local papers = mod.save:get("boxPapers")
    local e = papers and (papers[n] or papers[tostring(n)])
    if type(e) == "string" then return { id = e, art = 1 } end
    if type(e) == "table" and type(e.id) == "string" then
      return { id = e.id, art = tonumber(e.art) or 1 }
    end
    return { id = "PLAIN", art = 1 }
  end

  local function setPaperEntry(n, id, art)
    local papers = mod.save:get("boxPapers")
    if not papers then
      papers = {}
      mod.save:set("boxPapers", papers)
    end
    papers[n] = { id = id, art = art }
    papers[tostring(n)] = nil
  end

  local function paperIdOf(n)
    local e = paperEntry(n)
    local id = resolvePaper(e.id, e.art, n)
    return WALLPAPER_BY_ID[id] and id or "PLAIN"
  end

  local function paperOf(n, entry)
    local id = entry and resolvePaper(entry.id, entry.art, n) or paperIdOf(n)
    return WALLPAPER_BY_ID[id] or WALLPAPER_BY_ID.PLAIN
  end

  -- the artist of the wallpaper this box is wearing
  local function artOf(n, entry)
    local e = entry or paperEntry(n)
    local id, art = resolvePaper(e.id, e.art, n)
    local list = artFor(id)
    return list[math.max(1, math.min(#list, art))] or list[1]
  end

  return {
    paperIdOf = paperIdOf,
    paperOf = paperOf,
    faveIndexOf = faveIndexOf,
    paperEntry = paperEntry,
    toggleFave = toggleFave,
    setPaperEntry = setPaperEntry,
    artOf = artOf,
  }
end
