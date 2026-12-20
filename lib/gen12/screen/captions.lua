-- Captions, notices and outlines
return function(mod, lib)
  local Font = require("src.render.Font")
  local bandAlpha = lib("gen12/settings").bandAlpha
  local layout = lib("gen12/layout").layout

  return function(game, self, parts)
    local function say(text)
      self.notice = text
      self.noticeAt = love.timer and love.timer.getTime() or 0
    end

    local function outline(x, y, w, h)
      love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    end

    local TEXT_X = 4
    -- an 8-pixel glyph with a little air, for both bands
    local CAPTION_BAND = 14

    -- Black on solid bands; below SOLID, the ink captionInk chose.
    local inkColour = nil
    local function setInk(ink) inkColour = ink end

    local function caption(text, x, y)
      local c = inkColour
      if bandAlpha() and c then
        love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
        local advance = Font.draw(text, x, y)
        love.graphics.setColor(0, 0, 0, 1)
        return advance
      end
      return Font.draw(text, x, y)
    end
    local function footerY() return layout(game).h - 12 end

    local function fitTo(text, maxW)
      text = tostring(text or "")
      while #text > 1 and Font.width(text) > maxW do
        text = text:sub(1, #text - 1)
      end
      return text
    end

    local function fit(text) return fitTo(text, layout(game).w - TEXT_X * 2) end

    parts.say = say
    parts.outline = outline
    parts.fitTo = fitTo
    parts.TEXT_X = TEXT_X
    parts.CAPTION_BAND = CAPTION_BAND
    parts.setInk = setInk
    parts.caption = caption
    parts.footerY = footerY
    parts.fit = fit
  end
end
