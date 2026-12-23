-- WHAT'S NEW: the pages, when they open by themselves, and drawing them
return function(mod, lib)
  local Font = require("src.render.Font")
  local Strings = require("src.core.Strings")
  local layout = lib("gen12/layout").layout

  local PAGES = lib("gen12/news_pages")
  local ACCENT = { 32 / 255, 96 / 255, 208 / 255 }

  -- "1.26.0" as { 1, 26, 0 }; a prerelease compares on its release numbers
  local function numbersOf(version)
    local out = {}
    for n in tostring(version):gmatch("%d+") do out[#out + 1] = tonumber(n) end
    return out
  end

  -- Older-than, not different-from: a save from a newer build must not be told
  -- about features this one does not have. No stamp is a first install.
  local function olderThan(seen, target)
    if seen == nil or seen == "" then return true end
    if seen == target then return false end
    local a, b = numbersOf(seen), numbersOf(target)
    for i = 1, math.max(#a, #b) do
      local x, y = a[i] or 0, b[i] or 0
      if x ~= y then return x < y end
    end
    return false
  end

  return function(game, self, parts)
    local fitTo, markTrueColor = parts.fitTo, parts.markTrueColor
    local outline = parts.outline

    local function newsSeen()
      local ok, value = pcall(function() return mod.save:get("newsSeen") end)
      return ok and value or nil
    end

    local function closeNews()
      self.news = nil
      pcall(function() mod.save:set("newsSeen", self.newsVersion) end)
    end

    local function openNews()
      self.news = { page = 1 }
    end
    self.newsPages = PAGES
    self.openNews = openNews

    -- armed here: inside draw it would run again every frame
    if olderThan(newsSeen(), self.newsVersion) then openNews() end
    self.newsOlderThan = olderThan

    -- Laid out in CLASSIC pixels and drawn at whole scale.
    local function newsScale(L)
      return math.max(1, math.floor(L.cell / 28))
    end
    local function newsRect(L)
      local k = newsScale(L)
      local w = math.min(L.w - 8, 152 * k)
      local h = math.min(L.h - 8, 136 * k)
      local x = math.floor((L.w - w) / 2)
      local y = math.floor((L.h - h) / 2)
      return x - x % 8, y - y % 8, w, h, k
    end
    self.newsRect = newsRect
    -- in font pixels: the panel less its margins, over its scale
    local function newsInner(L)
      local _, _, w, _, k = newsRect(L)
      return math.floor((w - 16 * k) / k)
    end
    self.newsInner = newsInner

    local function wrapTo(text, maxW)
      local out, line = {}, nil
      for word in tostring(text or ""):gmatch("%S+") do
        local try = line and (line .. " " .. word) or word
        if Font.width(try) <= maxW or not line then
          line = try
        else
          out[#out + 1] = line
          line = word
        end
      end
      out[#out + 1] = line or ""
      return out
    end
    self.wrapNews = wrapTo

    -- The framed white page over the grid; COMPARE's too. paint() gets where to
    -- write, one font pixel, the width inside and the page's bottom.
    local function drawPage(paint)
      local L = layout(game)
      local x, y, w, h, k = newsRect(L)
      local g = love.graphics
      g.setColor(1, 1, 1, 1)
      g.rectangle("fill", x, y, w, h)
      g.setColor(0, 0, 0, 1)
      outline(x, y, w, h)
      outline(x + 2, y + 2, w - 4, h - 4)

      local inner = newsInner(L)
      local scaled = k > 1 and pcall(function()
        g.push()
        g.translate(x, y)
        g.scale(k, k)
      end)
      -- `step` is one font pixel; if the transform did not take, the page is
      -- drawn small
      local left, top, step = x, y, k
      if scaled then left, top, step = 0, 0, 1 end
      local bottom = top + (scaled and h / k or h)
      left = left + 8 * step
      g.setColor(0, 0, 0, 1)
      paint(left, top + 8 * step, step, inner, bottom)
      if scaled then pcall(g.pop) end
      -- real colours, or the shade remap greys the accent
      markTrueColor(x, y, w, h)
      g.setColor(0, 0, 0, 1)
    end

    local function drawNews()
      local page = PAGES[self.news.page]
      if not page then return end
      local g = love.graphics
      drawPage(function(left, ty, step, inner, bottom)
        Font.draw(fitTo(Strings("%s %s", page.title, self.newsVersion), inner), left, ty)
        ty = ty + 14 * step
        for _, entry in ipairs(page.lines) do
          for _, line in ipairs(wrapTo(entry[1], inner)) do
            if ty + 8 * step <= bottom - 14 * step then
              if entry[2] then g.setColor(ACCENT[1], ACCENT[2], ACCENT[3], 1)
              else g.setColor(0, 0, 0, 1) end
              Font.draw(line, left, ty)
              ty = ty + 10 * step
            end
          end
        end

        g.setColor(0, 0, 0, 1)
        local keys = self.news.page >= #PAGES and "A:CLOSE" or "A:NEXT B:EXIT"
        Font.draw(fitTo(Strings("%d/%d %s", self.news.page, #PAGES, keys), inner),
          left, bottom - 12 * step)
      end)
    end

    local function updateNews()
      local input = game.input
      if input:wasPressed("b") then
        closeNews()
      elseif input:wasPressed("a") or input:wasPressed("right")
             or input:wasPressed("start") then
        if self.news.page >= #PAGES then
          closeNews()
        else
          self.news.page = self.news.page + 1
        end
      elseif input:wasPressed("left") then
        self.news.page = math.max(1, self.news.page - 1)
      end
    end

    parts.drawPage = drawPage
    parts.openNews = openNews
    parts.updateNews = updateNews
    parts.drawNews = drawNews
  end
end
