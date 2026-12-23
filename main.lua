-- Gen 3 Box: a Ruby/Sapphire-style storage screen.
--
-- lib/gen12 is the mod's own screen for Red, Blue, Yellow and Gold; lib/gen3
-- adds to the one Ruby, Sapphire, Emerald, FireRed and LeafGreen already have.
-- This file loads them and opens the first from the START menu and the PC.

-- Bump when a page of WHAT'S NEW describes something a player could not do
-- before, never on a bug fix: every player gets the panel again.
local NEWS_VERSION = "1.28.0"

local SCREEN = "Gen3Box"

-- Runs a file of lib/ once and returns what it made. require() does not reach a
-- mod's own files. A missing or broken one is an error: the mod must not load
-- half a screen.
local function loader(mod)
  local loaded = {}
  local function lib(name)
    if loaded[name] == nil then
      local path = "lib/" .. name .. ".lua"
      local source = mod:read(path)
      if not source then
        error(("%s is missing from %s: reinstall the mod"):format(path, mod.path), 0)
      end
      local chunk, err = load(source, "@" .. mod.path .. "/" .. path)
      if not chunk then error(("%s did not compile: %s"):format(path, err), 0) end
      loaded[name] = chunk()(mod, lib) or true
    end
    return loaded[name]
  end
  return lib
end

local function isGen3Boot(mod)
  if mod.generation ~= nil then return mod.generation == 3 end
  local ok, generation = pcall(function()
    return require("src.core.GameVersion").generation()
  end)
  return ok and generation == 3
end

-- Gen 3 has no registry or hook for its storage screen, so these patch
-- PcChrome and BoxStorageUI and fall through for anything that is not ours.
-- Each one wraps what the one before it left, so the order matters.
local GEN3_PARTS = { "options", "chrome", "menu", "view", "view_draw", "touch", "news", "pc" }

return function(mod)
  local Strings = require("src.core.Strings")
  local lib = loader(mod)
  if isGen3Boot(mod) then
    for _, part in ipairs(GEN3_PARTS) do lib("gen3/" .. part) end
    return
  end

  -- the Gen 1 and Gold screen; every file is loaded here, so a broken one
  -- stops the mod at boot
  local settings = lib("gen12/settings")
  local wallpapers = lib("gen12/wallpapers")
  local painter = lib("gen12/painter")
  local newScreen = lib("gen12/screen")
  local touch = lib("gen12/touch")

  -- Other mods draw through paintWallpaper and reshadeWallpaper: keep the names
  -- and signatures.
  mod.exports.wallpapers = wallpapers.WALLPAPERS
  mod.exports.wallpaperArt = wallpapers.WALLPAPER_ART
  mod.exports.paintWallpaper = painter.drawWallpaper
  mod.exports.reshadeWallpaper = painter.reshade

  mod.content.screens:register(SCREEN, { new = function(game)
    local screen = newScreen(game, NEWS_VERSION)
    touch.watch(screen)
    return screen
  end })

  -- Both hooks call next first, so another mod's row survives.

  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    local out = next(game, items)
    if type(out) ~= "table" or not settings.onStart() then return out end
    return mod.ui.insertBefore(out, "SAVE", {
      label = Strings("BOXES"),
      onSelect = function() mod.ui.push(game, SCREEN) end,
    })
  end)

  -- The row is "SOMEONE'S PC" until you meet Bill and "BILL'S PC" after.
  local BOX_ROWS = { "BILL'S PC", "SOMEONE'S PC" }

  mod.hooks:wrap("ui.pc.items", function(next, game, items)
    local out = next(game, items)
    if type(out) ~= "table" or not settings.onPC() then return out end
    local row = {
      label = Strings("BOXES"),
      onSelect = function() mod.ui.push(game, SCREEN) end,
    }
    if settings.isGen2(game) then
      -- On Gold this hook fires at the storage system and at the player's item
      -- PC; only the storage menu has a row with id "changebox".
      local isStorage = false
      for _, entry in ipairs(out) do
        if entry.id == "changebox" then
          isStorage = true
          break
        end
      end
      if not isStorage then return out end
      table.insert(out, 1, row)
      return out
    end
    for _, anchor in ipairs(BOX_ROWS) do
      for _, entry in ipairs(out) do
        if entry.label == anchor then
          return mod.ui.insertAfter(out, anchor, row)
        end
      end
    end
    table.insert(out, 1, row)
    return out
  end)
end
