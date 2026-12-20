-- The picture of one Pokemon
return function(mod, lib)
  local Assets = require("src.render.Assets")
  local Sprites = require("src.pokemon.Sprites")
  local defOf = lib("gen12/storage").defOf

  -- A Gold egg is a whole Pokemon with `isEgg = true`: its species, level and
  -- palette are the hatchling's and must never be shown (issue #8). The picture
  -- is the one the engine's own box draws, or ICON_EGG's first frame for a
  -- cache extracted before EggPic existed.
  local function eggArt(game)
    local data = game and game.data or {}
    local gfx = data.gen2MenuGfx and data.gen2MenuGfx.eggHatch
    if gfx and type(gfx.egg) == "string" then
      local ok, img = pcall(Assets.image, gfx.egg)
      if ok and img then return img, nil end
    end
    local icons = data.gen2Icons and data.gen2Icons.icons
    local entry = icons and icons.ICON_EGG
    if not (entry and type(entry.image) == "string") then return nil end
    local ok, img = pcall(Assets.image, entry.image)
    if not (ok and img) then return nil end
    local w = entry.width or 16
    local h = math.min(entry.height or 16, img:getHeight())
    if (entry.frames or 1) > 1 then h = math.floor(h / entry.frames) end
    local okQ, quad = pcall(love.graphics.newQuad, 0, 0, w, h,
      img:getWidth(), img:getHeight())
    if not okQ then return nil end
    return img, quad
  end

  -- nil when the path is not an image this screen can draw: a pack can answer
  -- with something else, and Assets.image can return nil without throwing
  local function imageAt(path)
    if type(path) ~= "string" or path == "" then return nil end
    local ok, img = pcall(Assets.image, path)
    return ok and img or nil
  end

  -- An Unown's letter is a property of the mon, and the species record's
  -- spriteFront is letter A (issue #7).
  local function unownForm(game, mon, def)
    local ok, Unown = pcall(require, "src.core.gen2.Unown")
    if not ok or type(Unown) ~= "table" or mon.species ~= Unown.SPECIES then return nil end
    local letter = Unown.monLetter(mon)
    if not letter then return nil end
    -- With no `letters` table formSprite falls back to letter A's picture
    -- (src/core/gen2/Unown.lua). Comparing paths would reject a real A, so the
    -- table itself is asked.
    local named = def.letters and Unown.name(Unown.index(letter))
    if not (named and def.letters[named]) then return nil end
    return Unown.formSprite(game.data and game.data.pokemon, letter)
  end

  -- image, trueColor, path, quad. `trueColor` means the art is already coloured
  -- (issue #4); the quad is set only for an egg's icon.
  local function picOf(game, mon)
    -- Before any sprite pack: one keyed by species would show the hatchling.
    -- No path goes back, so nothing tries to animate an egg.
    if mon and mon.isEgg then
      local img, quad = eggArt(game)
      return img, false, nil, quad
    end
    local def = defOf(game, mon)
    if not def then return nil end

    -- For Unown the form beats the pack: `pokemon.sprite` is keyed by species,
    -- so a pack would put one picture on all twenty-six forms. A pack that draws
    -- the forms provides them through the species' `letters`.
    local form = unownForm(game, mon, def)
    local img = imageAt(form)
    if img then return img, def.trueColor and true or false, form end

    -- what this particular Pokemon looks like
    local ok, path, trueColor = pcall(Sprites.path, game.data,
      mon.species, "front", { mon = mon, kind = "summary" })
    img = ok and imageAt(path)
    if img then return img, trueColor and true or false, path end

    -- The species record: an engine with no seam, a wrapper that threw, or art
    -- this screen cannot draw.
    return imageAt(def.spriteFront), def.trueColor and true or false, def.spriteFront
  end

  -- ------- packs that number their frames
  --
  -- `pokemon.sprite` always answers frame one; the frames beside it are the
  -- same name with the next number (.../25/001.png). The run must start at 1,
  -- or `025.png` would walk into the next species. Cached by path, so a shiny
  -- gets its own set.
  local ANIM_MAX = 64    -- a bad match stops here rather than never
  local ANIM_EVERY = 6   -- logic steps per sprite frame, about 10fps
  local frameCache = {}

  -- false when the art has no second frame
  local function framesOf(path, firstImg)
    local dir, num, ext = path:match("^(.*[/\\])(%d+)(%.[%a%d]+)$")
    if not dir or tonumber(num) ~= 1 then return false end
    local pattern = "%s%0" .. #num .. "d%s"
    local frames = { firstImg }
    for i = 2, ANIM_MAX do
      local img = imageAt(pattern:format(dir, i, ext))
      if not img then break end
      frames[i] = img
    end
    return #frames > 1 and frames
  end

  local function animFrameFor(path, firstImg, tick)
    if type(path) ~= "string" or not firstImg then return firstImg end
    local frames = frameCache[path]
    if frames == nil then
      frames = framesOf(path, firstImg)
      frameCache[path] = frames
    end
    if not frames then return firstImg end
    return frames[1 + math.floor((tick or 0) / ANIM_EVERY) % #frames]
  end

  return {
    picOf = picOf,
    animFrameFor = animFrameFor,
  }
end
