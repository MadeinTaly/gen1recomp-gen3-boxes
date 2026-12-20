-- The surface the screen asks for, and how a window point maps onto it
return function(mod, lib)
  local settings = lib("gen12/settings")
  local fullOn, isGen2 = settings.fullOn, settings.isGen2
  local layout = lib("gen12/layout").layout
  local paperIdOf = lib("gen12/papers").paperIdOf

  return function(game, self, parts)
    -- Game:draw asks the top state for its size before anything is drawn.
    function self:uiSize()
      local L = layout(game)
      return L.w, L.h
    end

    -- FULL SCREEN on Gold: Game2 never asks for uiSize, but hands the window to
    -- a state that answers drawsWidescreen.
    function self:wantsFillScale()
      return fullOn() and not isGen2(game)
    end

    function self:drawsWidescreen()
      return isGen2(game) and fullOn()
    end

    function self:drawWidescreen(winW, winH)
      local L = layout(game)
      -- The only place that knows how a window point maps back onto this
      -- surface on Gold; read by toUI.
      self.touchXform = nil
      -- FULL fills the window; BIG, a fixed size, stays on whole pixels.
      local fit = math.min(winW / L.w, winH / L.h)
      local scale = L.full and fit or math.max(1, math.floor(fit))
      local ox = math.floor((winW - L.w * scale) / 2)
      local oy = math.floor((winH - L.h * scale) / 2)
      self.touchXform = { ox = ox, oy = oy, sx = scale, sy = scale }
      love.graphics.push()
      love.graphics.translate(ox, oy)
      love.graphics.scale(scale, scale)
      self:draw()
      love.graphics.pop()
    end

    -- Pointer events carry window units and the cells are laid out on this
    -- screen's own surface. On Gold drawWidescreen records the transform; on
    -- Gen 1 the renderer scales, and frameRects has its origin and draw scale.
    local function toUI(x, y)
      local t = self.touchXform
      if t and t.sx and t.sx > 0 and t.sy and t.sy > 0 then
        return (x - t.ox) / t.sx, (y - t.oy) / t.sy
      end
      local okR, Renderer = pcall(require, "src.render.Renderer")
      if not okR then return x, y end
      local ok, r = pcall(function() return Renderer:frameRects() end)
      if ok and type(r) == "table" and r.Ux and r.Ux > 0
         and r.Uy and r.Uy > 0 then
        return (x - (r.uox or 0)) / r.Ux, (y - (r.uoy or 0)) / r.Uy
      end
      -- no transform to be had: the raw point is right on an unscaled boot
      return x, y
    end
    self.toUI = toUI

    self.layout = function() return layout(game) end

    self.paperIdOf = paperIdOf
  end
end
