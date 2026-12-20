-- Paints a wallpaper on a surface of any size
return function(mod, lib)
  local Assets = require("src.render.Assets")
  local drawPattern = lib("gen12/scenes").drawPattern
  local animateOn = lib("gen12/settings").animateOn

  -- A scene's colour by its brightness, 0..255.
  local function luma(c) return 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3] end

  -- Black captions, or white when the scene's palette is dark.
  local function captionInk(paper)
    local palette = paper.palette
    if not palette then return nil end
    local total = 0
    for i = 1, 4 do total = total + luma(palette[i]) end
    return total / 4 < 110 and { 255, 255, 255 } or { 0, 0, 0 }
  end

  -- The bands take the scene's lightest tone, so they belong to the picture; nil
  -- when none is light enough to hold black text.
  local function bandTint(paper)
    local best
    for i = 1, paper.palette and 4 or 0 do
      local c = paper.palette[i]
      if not best or luma(c) > luma(best) then best = c end
    end
    return best and luma(best) >= 170 and best or nil
  end

  -- Pixels per tick for the slow pan of a still layer.
  local STILL_DRIFT = 0.03

  local artImages = {}
  local function artImage(layer)
    if not layer.image then return nil end
    local hit = artImages[layer.image]
    if hit ~= nil then return hit or nil end
    local ok, img = pcall(Assets.image, layer.image)
    artImages[layer.image] = (ok and img) or false
    return (ok and img) or nil
  end

  -- How far a layer `span` wide has slid left on a surface `w` wide. Only what
  -- loops slides; a still one is centred and panned over the width it has spare.
  local function slideOf(layer, span, w, t)
    local speed, spare = layer.speed or 0, span - w
    if speed > 0 then return math.floor(t * speed) % span end
    if spare <= 0 then return 0 end
    if layer.still then return math.floor(spare / 2) end
    local u = (t * STILL_DRIFT + spare / 2) % (2 * spare)
    return math.floor(u <= spare and u or (2 * spare - u))
  end

  local function drawLayer(layer, img, w, h, t)
    local okDim, iw, ih = pcall(function() return img:getWidth(), img:getHeight() end)
    if not (okDim and iw and iw > 0 and ih and ih > 0) then return false end
    -- The smallest whole scale that covers, capped at two: past that the pixels
    -- are too big, so what is left uncovered is repeated instead.
    local scale = math.max(1, math.min(2, math.max(math.ceil(h / ih), math.floor(w / 160))))
    local span, rows = iw * scale, ih * scale
    local ox = slideOf(layer, span, w, t)
    -- a layer taller than the surface is cropped from the middle
    local oy = rows >= h and math.floor((rows - h) / 2) or 0
    return (pcall(function()
      love.graphics.setColor(1, 1, 1, 1)
      local y = -oy
      repeat
        for x = -ox, w - 1, span do love.graphics.draw(img, x, y, 0, scale, scale) end
        y = y + rows
      until y >= h
    end))
  end

  -- An artist's style: its layers, back to front. False when nothing drew.
  local function drawArt(style, w, h, t)
    local layers = style and (style.layers or (style.image and { style }))
    if not layers then return false end
    local drew = false
    for _, layer in ipairs(layers) do
      local img = artImage(layer)
      if img and drawLayer(layer, img, w, h, t) then drew = true end
    end
    love.graphics.setColor(0, 0, 0, 1)
    return drew
  end

  -- Scenes draw past their own edges. On Gen 1 the UI canvas clips them; Gold
  -- composes states straight into a window-sized canvas, so each scene is
  -- painted on a canvas of its own size and blitted. Not a scissor: that is in
  -- window coordinates and hid every wallpaper on Gold.
  --
  -- Kept per size: one full-screen frame asks for up to four.
  local paperSurfaces, paperSurfaceN = {}, 0
  local function surfaceFor(w, h)
    local key = w .. "x" .. h
    local hit = paperSurfaces[key]
    if hit ~= nil then return hit or nil end
    if paperSurfaceN >= 4 then paperSurfaces, paperSurfaceN = {}, 0 end
    local ok, made = pcall(love.graphics.newCanvas, w, h)
    local canvas = (ok and made) or false
    if canvas then pcall(canvas.setFilter, canvas, "nearest", "nearest") end
    paperSurfaces[key] = canvas
    paperSurfaceN = paperSurfaceN + 1
    return canvas or nil
  end

  local function onOwnSurface(w, h, paint)
    local g = love.graphics
    local canvas = g.newCanvas and surfaceFor(w, h)
    if not canvas then return paint() end
    local previous = g.getCanvas and g.getCanvas() or nil
    local pushed = false
    local ok = pcall(function()
      -- a canvas does not reset the transform
      g.push()
      pushed = true
      g.origin()
      g.setCanvas(canvas)
      g.clear(0, 0, 0, 0)
      paint()
    end)
    -- Restore the caller even if the painter failed inside a panel.
    g.setCanvas(previous)
    if pushed then g.pop() end
    if ok then
      g.setColor(1, 1, 1, 1)
      if pcall(g.draw, canvas, 0, 0) then return end
    end
    paint()
  end

  -- A style may carry its own palette or pattern.
  local function reshade(paper, style)
    if not (style and paper and (style.palette or style.pattern)) then
      return paper
    end
    return {
      id = paper.id,
      pattern = style.pattern or paper.pattern,
      palette = style.palette or paper.palette,
    }
  end

  local function drawWallpaper(paper, w, h, style, tick)
    paper = reshade(paper, style)
    if paper.pattern == "PLAIN" or not paper.palette then return end
    local t = animateOn() and (tick or 0) or 0
    -- an artist's layers first: if they draw, the scene is not needed
    if style and (style.layers or style.image) then
      local drew = false
      onOwnSurface(w, h, function() drew = drawArt(style, w, h, t) end)
      if drew then return end
    end

    onOwnSurface(w, h, function()
      local k = math.max(1, math.floor(math.min(w / 160, h / 144)))
      local pushed = k > 1 and pcall(love.graphics.push)
      local scaled = pushed and pcall(love.graphics.scale, k, k)
      if pushed and not scaled then love.graphics.pop() end
      if not scaled then k = 1 end
      local ok, err = pcall(drawPattern, paper, w / k, h / k, t)
      if scaled then love.graphics.pop() end
      if not ok then error(err, 0) end
    end)
  end

  return {
    captionInk = captionInk,
    bandTint = bandTint,
    drawArt = drawArt,
    reshade = reshade,
    drawWallpaper = drawWallpaper,
  }
end
