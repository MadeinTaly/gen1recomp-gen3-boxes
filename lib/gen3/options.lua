-- The options of a Gen 3 boot, and the choices the box menu saves over them
return function(mod, lib)
  local catalog = lib("gen3/catalog")
  local POINTERS, SHADOWS = catalog.POINTERS, catalog.SHADOWS
  local SKINS = catalog.SKINS

local function choiceRows(list)
  local out = {}
  for _, e in ipairs(list) do out[#out + 1] = { e.name, e.id } end
  return out
end

  mod.options:define({
    -- Same rows, keys and defaults as on Gen 1 and 2, minus the ones about that
    -- screen's own drawing.
    { key = "access", label = "OPEN FROM", type = "choice", default = "both",
      choices = { { "START+PC", "both" }, { "START", "start" }, { "PC", "pc" } } },
    { key = "heal", label = "BOX HEALS", type = "toggle", default = false },
    { key = "fullscreen", label = "FULL SCREEN", type = "toggle", default = true },
    { key = "touch", label = "TOUCH", type = "toggle", default = true },
    { key = "placeCry", label = "PLACE CRY", type = "toggle", default = true },
    { key = "gen3_wallpapers", label = "EXTRA WALLPAPERS", type = "toggle", default = true },
    { key = "gen3_skin", label = "BOX SKIN", type = "choice", default = "original",
      choices = choiceRows(SKINS) },
    { key = "gen3_pointer", label = "BOX POINTER", type = "choice", default = "hand",
      choices = choiceRows(POINTERS) },
    { key = "gen3_shadow", label = "POINTER SHADOW", type = "choice", default = "soft",
      choices = choiceRows(SHADOWS) },
    { key = "gen3_card", label = "PKMN DATA CARD", type = "toggle", default = true },
    { key = "gen3_ivev", label = "SHOW IV/EV", type = "toggle", default = true },
    -- What moves Pokemon ships off. MOVE MANY ticks them in ALL BOXES.
    { key = "moveMany", label = "MOVE MANY", type = "toggle", default = false,
      visible_if = { key = "fullscreen", equals = true } },
    { key = "presets", label = "PARTY PRESETS", type = "toggle", default = false },
    { key = "livingDex", label = "LIVING DEX", type = "toggle", default = false },
  })

  local function option(key, default)
    local ok, v = pcall(function() return mod.options:get(key) end)
    if ok and v ~= nil then return v end
    return default
  end
  -- the box menu writes to the save; the option is what a fresh save starts from
  local function chosen(key, default)
    local ok, v = pcall(function() return mod.save:get(key) end)
    if ok and v ~= nil then return v end
    return option(key, default)
  end
  local function choose(key, value) pcall(function() mod.save:set(key, value) end) end

  local function find(list, id)
    for i, e in ipairs(list) do if e.id == id then return e, i end end
    return list[1], 1
  end

  return {
    option = option,
    chosen = chosen,
    find = find,
    choose = choose,
  }
end
