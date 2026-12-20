-- Overworld sprites from Wilds of Kanto. A whole 16-pixel sprite beats a halved
-- battle pic in a CLASSIC cell. The other mod
-- (github.com/YoDrehDenSwagAuf/overworld-spawn-mod) is asked at runtime for an
-- image; nothing of its art is copied here, and every call into it is pcalled.
-- Its def follows SpriteRenderer's contract: one image, frames stacked
-- vertically, frame 0 facing down.
return function(mod, lib)
  local Assets = require("src.render.Assets")

  local OW_MOD_ID = "overworld_wild_spawns"
  local OW_BLACK_PROVIDER_ID = "black" -- SpriteProviders.ID.BLACK

  -- The resolver that mod uses for its own party-menu icons, so the one known to
  -- work. It takes the mon, for form and shininess.
  local function viaPartyIcon(exports, game, mon)
    local service = exports.follower and exports.follower.spriteService
    if not service or type(service.resolvePartyIconDef) ~= "function" then return nil end
    local ok, def = pcall(function() return service:resolvePartyIconDef(mon, game) end)
    if not ok or type(def) ~= "table" or not def.image then return nil end
    return def, service
  end

  -- The documented general seam. A nil style is the player's own Sprite Style
  -- setting. Its black silhouette means every provider failed.
  local function viaProviders(exports, game, mon)
    local providers = exports.spriteProviders
    if not providers or type(providers.resolve) ~= "function" then return nil end
    local ok, result = pcall(function()
      return providers:resolve(nil, mon.species, nil, game)
    end)
    if not ok or type(result) ~= "table" or not result.def
        or result.error or result.providerId == OW_BLACK_PROVIDER_ID then
      return nil
    end
    return result.def.image and result.def or nil
  end

  -- The service's loader knows that mod's true-colour handling.
  local function imageOf(def, service)
    if service and type(service.getPartyIconImage) == "function" then
      local ok, img = pcall(function() return service:getPartyIconImage(def.image) end)
      if ok and img then return img end
    end
    local ok, img = pcall(Assets.image, def.image)
    return ok and img or nil
  end

  local function resolve(game, mon)
    local ok, handle = pcall(mod.find, OW_MOD_ID)
    if not ok or not handle or not handle.exports then return nil end
    local def, service = viaPartyIcon(handle.exports, game, mon)
    if not def then def = viaProviders(handle.exports, game, mon) end
    local img = def and imageOf(def, service)
    if not img then return nil end
    local okDim, w, sheetH = pcall(function() return img:getWidth(), img:getHeight() end)
    if not okDim or not w or not sheetH or w <= 0 or sheetH <= 0 then return nil end
    local frames = def.frames
    if type(frames) ~= "number" or frames < 1 then frames = 1 end
    local h = sheetH / frames
    local okQuad, quad = pcall(love.graphics.newQuad, 0, 0, w, h, w, sheetH)
    if not okQuad or not quad then return nil end
    -- in that mod an unset trueColor means full colour
    return { image = img, quad = quad, w = w, h = h, trueColor = def.trueColor ~= false }
  end

  return function(game, self, parts)
    -- Cached by the mon, not its species: a shiny and a normal one differ
    -- (issue #2).
    function parts.owSpriteFor(mon)
      local cached = self.owSpriteCache[mon]
      if cached == nil then
        cached = resolve(game, mon) or false
        self.owSpriteCache[mon] = cached
      end
      return cached or nil
    end
  end
end
