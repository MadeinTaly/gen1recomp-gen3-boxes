-- A Pokemon's picture in a cell
return function(mod, lib)
  local Assets = require("src.render.Assets")
  local settings = lib("gen12/settings")
  local isGen2, owSpritesOn = settings.isGen2, settings.owSpritesOn
  local layoutLib = lib("gen12/layout")
  local LAYOUT, layout = layoutLib.LAYOUT, layoutLib.layout
  local defOf = lib("gen12/storage").defOf
  local pictures = lib("gen12/pictures")
  local animFrameFor, picOf = pictures.animFrameFor, pictures.picOf

  return function(game, self, parts)
    local index, list = parts.index, parts.list
    local owSpriteFor, remapOff = parts.owSpriteFor, parts.remapOff

    -- A sprite mod can answer any size, so it is never assumed. Whole factors
    -- both ways: two-bit pixel art smears at 0.6.
    local function scaleFor(w, h, cell)
      local m = math.max(w, h)
      if m <= 0 then return 1 end
      if m <= cell then return math.max(1, math.floor(cell / m)) end
      return 1 / math.ceil(m / cell)
    end

    local function picScale(img, cell)
      return scaleFor(img:getWidth(), img:getHeight(), cell)
    end

    self.picScale = picScale

    local function spriteToDraw(mon)
      -- that mod resolves by species and would draw the hatchling (#8)
      if owSpritesOn() and not mon.isEgg
          and layout(game).cell == LAYOUT.classic.cell then
        local sprite = owSpriteFor(mon)
        if sprite then
          return { kind = "ow", sprite = sprite, trueColor = sprite.trueColor }
        end
      end
      local img, trueColor, path, quad = picOf(game, mon)
      if img and quad then
        return { kind = "battle", img = img, quad = quad, trueColor = false }
      end
      if img then
        -- CLASSIC draws a battle pic halved, too small to animate
        if layout(game).cell > LAYOUT.classic.cell then
          img = animFrameFor(path, img, self.paperTick)
        end
        return { kind = "battle", img = img, trueColor = trueColor }
      end
      return nil
    end
    self.spriteToDraw = spriteToDraw

    -- ------- full-colour art and the shade remap (issue #4)
    --
    -- Under a palette zone the shader reads pixels as four DMG greys, which
    -- ruins art that is already coloured. A rect reported here is re-blitted
    -- unshaded. `false` remembers that this engine has no markTrueColor.
    local paletteFX
    local function markTrueColor(x, y, w, h)
      if w <= 0 or h <= 0 then return end
      if paletteFX == nil then
        local okFX, fx = pcall(require, "src.render.PaletteFX")
        paletteFX = okFX and type(fx) == "table"
          and type(fx.markTrueColor) == "function" and fx or false
      end
      if not paletteFX then return end
      pcall(paletteFX.markTrueColor, x, y, w, h)
    end

    local function isShiny(mon)
      if not (mon and mon.dvs) then return false end
      local ok, shiny = pcall(function()
        return require("src.pokemon.Stats").isShiny(mon.dvs)
      end)
      return ok and shiny or false
    end

    -- The species' four colours. Gen 1's PaletteFX.monPal answers nil on Gold,
    -- which keeps its own table and gives a shiny its own pair.
    local function monColours(species, mon)
      if isGen2(game) then
        local ok, colours = pcall(function()
          return require("src.world.gen2.Palettes").monColors(
            game.data and game.data.gen2Palettes, species, isShiny(mon))
        end)
        return ok and colours or nil
      end
      return require("src.render.PaletteFX").monPal(game.data, species)
    end

    -- true once the species' shader is set
    local function setPicShader(species, mon)
      local okFX, FX = pcall(require, "src.render.PaletteFX")
      if not (okFX and type(FX.shader) == "function") then return false end
      local colors = monColours(species, mon)
      local ok, shader = pcall(FX.shader)
      return colors and ok and shader and pcall(FX.sendColors, shader, colors)
        and pcall(love.graphics.setShader, shader)
    end

    -- `species` nil means the picture is drawn as it is.
    local function paintPic(img, quad, x, y, k, species, mon)
      local shaded = species and setPicShader(species, mon)
      if quad then
        pcall(love.graphics.draw, img, quad, x, y, 0, k, k)
      else
        pcall(love.graphics.draw, img, x, y, 0, k, k)
      end
      if shaded then pcall(love.graphics.setShader) end
    end

    -- ------- Crystal's own animation
    --
    -- The engine extracts `anim` with a `sheet` and a `count`: a column of whole
    -- pictures, the base one on top. Each Unown letter carries its own.
    local animSheets = {}

    -- by identity: the grid is drawn from the save's own tables
    local function cursorMon()
      return self.held and self.held.mon or list()[index()]
    end

    local function crystalAnim(def, mon)
      if not def then return nil end
      local mode = settings.animMode()
      if mode == "off" then return nil end
      if mode == "one" and mon ~= cursorMon() then return nil end
      local rec = def.anim
      local okU, Unown = pcall(require, "src.core.gen2.Unown")
      if okU and type(Unown) == "table" and def.id == Unown.SPECIES then
        local letter = mon and Unown.monLetter(mon)
        local named = letter and Unown.name(Unown.index(letter))
        local form = named and def.letters and def.letters[named]
        rec = (form and form.anim) or rec
      end
      if not (rec and rec.sheet and rec.count and rec.count > 0) then
        return nil
      end
      local hit = animSheets[rec.sheet]
      if hit == nil then
        local ok, img = pcall(Assets.image, rec.sheet)
        hit = (ok and img) or false
        animSheets[rec.sheet] = hit
      end
      if not hit then return nil end
      local size = hit:getWidth()
      local total = rec.count + 1          -- the base picture, then the frames
      -- a flat rate; the per-frame durations are not read
      local at = math.floor((self.paperTick or 0) / 10) % total
      local okQ, quad = pcall(love.graphics.newQuad, 0, at * size,
        size, size, hit:getWidth(), hit:getHeight())
      if not okQ or not quad then return nil end
      return hit, quad, size
    end

    -- Where a picture w by h lands when it is centred in a cell at a whole scale.
    local function fitCell(w, h, x, y, cell)
      local k = scaleFor(w, h, cell)
      return x + (cell - w * k) / 2, y + (cell - h * k) / 2, k
    end

    local function drawPic(mon, x, y)
      local cell = layout(game).cell
      local chosen = spriteToDraw(mon)
      if not chosen then return end
      if chosen.kind == "ow" then
        local sprite = chosen.sprite
        local dx, dy, k = fitCell(sprite.w, sprite.h, x, y, cell)
        love.graphics.draw(sprite.image, sprite.quad, dx, dy, 0, k, k)
        if chosen.trueColor then markTrueColor(dx, dy, sprite.w * k, sprite.h * k) end
        return
      end
      local img, quad = chosen.img, chosen.quad
      local w, h = img:getWidth(), img:getHeight()
      -- ICON_EGG's first frame is as wide as its sheet
      if quad then h = w end
      -- CLASSIC is too small for it, and an egg's `anim` is the hatchling's
      if not quad and not mon.isEgg and not chosen.trueColor and cell > LAYOUT.classic.cell then
        local sheet, frame, size = crystalAnim(defOf(game, mon), mon)
        if sheet then img, quad, w, h = sheet, frame, size, size end
      end
      local dx, dy, k = fitCell(w, h, x, y, cell)
      local remap = self.remapNow
      if remap == nil then remap = remapOff() end
      -- the egg wears Gold's own EGG palette row, not the hatchling's
      local species = (not chosen.trueColor) and remap
        and (mon.isEgg and "EGG" or mon.species) or nil
      paintPic(img, quad, dx, dy, k, species, mon)
      if chosen.trueColor then markTrueColor(dx, dy, w * k, h * k) end
    end

    parts.markTrueColor = markTrueColor
    parts.drawPic = drawPic
  end
end
