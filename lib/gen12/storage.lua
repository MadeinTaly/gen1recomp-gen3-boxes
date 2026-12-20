-- Boxes, species and names
return function(mod, lib)
  local Strings = require("src.core.Strings")

  local function boxList(game) return game.save.boxes[game.save.currentBox] end

  local function defOf(game, mon) return game.data.pokemon[mon.species] end

  -- The species record can be missing: a save outlives the mod that added the
  -- species.
  local function nameOf(game, mon)
    -- An egg must never be called by its species (issue #8).
    if mon.isEgg then return mon.nickname or Strings("EGG") end
    local def = defOf(game, mon)
    return mon.nickname or (def and def.name) or mon.species or "?"
  end

  -- Names live in mod.save under boxNames. A save that went through a
  -- converter may hand the keys back as strings, so both are tried.
  local function boxName(n)
    local names = mod.save:get("boxNames")
    local custom = names and (names[n] or names[tostring(n)])
    if type(custom) == "string" and custom ~= "" then return custom end
    return Strings("BOX %d", n)
  end

  return {
    defOf = defOf,
    boxList = boxList,
    nameOf = nameOf,
    boxName = boxName,
  }
end
