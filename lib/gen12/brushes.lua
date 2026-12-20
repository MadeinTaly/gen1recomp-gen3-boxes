-- What the scenes are drawn with: the scene's four tones, its clock, and shapes
-- made of whole pixels. Scenes share a pixel grid and a 32-second loop at 60
-- ticks a second.
return function(mod, lib)
  local broadleaf = lib("gen12/broadleaf")

  local function shade(paper, n, alpha)
    local c = paper.palette and paper.palette[n]
    if not c then return end
    love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, alpha or 1)
  end

  -- The headless harness has no polygon: that shape is skipped there.
  local function poly(...)
    local f = love.graphics.polygon
    if f then f(...) end
  end

  -- Rows of rectangles, so the edge steps instead of feathering.
  local function disc(cx, cy, r)
    for dy = -r, r do
      local half = math.floor(math.sqrt(math.max(0, r * r - dy * dy)))
      if half > 0 then
        love.graphics.rectangle("fill", cx - half, cy + dy, half * 2, 1)
      end
    end
  end

  -- `paper` has the palette; w and h are the surface, t the tick.
  local function new(paper, w, h, t)
    local phase = (t % 1920) / 1920
    local tau = math.pi * 2
    local c = paper.palette
    local darkFirst = c[1][1] + c[1][2] + c[1][3] < c[4][1] + c[4][2] + c[4][3]
    local ink, shadow, leaf, light = darkFirst and 1 or 4, darkFirst and 2 or 3,
      darkFirst and 3 or 2, darkFirst and 4 or 1
    local function wave(turns, offset)
      return math.sin(tau * (phase * (turns or 1) + (offset or 0)))
    end
    local function rect(tone, alpha, x, y, rw, rh)
      if rw <= 0 or rh <= 0 then return end
      shade(paper, tone, alpha)
      love.graphics.rectangle("fill", math.floor(x), math.floor(y),
        math.max(1, math.floor(rw)), math.max(1, math.floor(rh)))
    end
    local function ball(tone, alpha, x, y, radius)
      shade(paper, tone, alpha)
      disc(math.floor(x), math.floor(y), math.max(1, math.floor(radius)))
    end
    local function stroke(tone, alpha, x1, y1, x2, y2, width)
      shade(paper, tone, alpha)
      x1, y1, x2, y2 = math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2)
      if x1 == x2 or y1 == y2 then
        love.graphics.rectangle("fill", math.min(x1, x2), math.min(y1, y2),
          math.abs(x2 - x1) + (width or 1), math.abs(y2 - y1) + (width or 1))
        return
      end
      local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
      for n = 0, steps do
        love.graphics.rectangle("fill", math.floor(x1 + (x2 - x1) * n / steps),
          math.floor(y1 + (y2 - y1) * n / steps), width or 1, width or 1)
      end
    end
    local function hash(i, salt)
      return math.floor(((i * 2654435761 + (salt or 0) * 2246822519) % 4294967296) / 65536)
    end
    local function cloud(x, y, size, tone, alpha)
      -- Paint the silhouette once: overlapping translucent discs leave dark seams.
      for dy = -4 * size, 2 * size do
        local left, right = math.huge, -math.huge
        for lobe = 0, 2 do
          local cx, cy = (2 + lobe * 3) * size, lobe == 1 and -size or 0
          local radius = (lobe == 1 and 3 or 2) * size
          if math.abs(dy - cy) <= radius then
            local half = math.floor(math.sqrt(radius * radius - (dy - cy)^2))
            left, right = math.min(left, cx - half), math.max(right, cx + half)
          end
        end
        if dy >= 0 then left, right = 0, size * 10 end
        if right > left then rect(tone, alpha, x + left, y + dy, right - left, 1) end
      end
    end
    local function haze(tone, bottom, topAlpha, bottomAlpha)
      for y = 0, math.ceil(bottom) - 1, 2 do
        rect(tone, topAlpha + (bottomAlpha - topAlpha) * y / math.max(1, bottom),
          0, y, w, math.min(2, math.ceil(bottom) - y))
      end
    end
    local function pine(x, base, size, tone, alpha)
      rect(tone, alpha, x - 1, base - size, 2, size)
      for tier = 0, 2 do
        local top = base - size * 5 + tier * size
        for dy = 0, size * 2 do
          local half = math.floor(dy * 0.55 + tier * size * 0.2)
          rect(tone, alpha, x - half, top + dy, half * 2 + 1, 1)
        end
      end
    end

    local function stars(count, bottom, tone)
      for i = 1, count do
        local x, y = hash(i, 4) % math.max(1, w), hash(i, 8) % math.max(1, bottom)
        local alpha = 0.28 + 0.4 * (wave(2 + i % 3, i * 0.137) + 1) / 2
        rect(tone, alpha, x, y, 1, 1)
        if i % 13 == 0 then
          rect(tone, alpha * 0.4, x - 1, y, 3, 1)
          rect(tone, alpha * 0.4, x, y - 1, 1, 3)
        end
      end
    end
    local function ripples(top, bottom, tone, alpha, count)
      for i = 0, count do
        local y = top + hash(i, 3) % math.max(1, bottom - top)
        local length = 3 + hash(i, 9) % 14
        local x = (hash(i, 2) + phase * (w + 40) * (1 + i % 2)) % (w + 40) - 20
        rect(tone, alpha * (0.55 + 0.45 * wave(2, i * 0.19)^2), x, y, length, 1)
      end
    end

    local b = {
      paper = paper, w = w, h = h, t = t, phase = phase, tau = tau,
      ink = ink, shadow = shadow, leaf = leaf, light = light,
      wave = wave, rect = rect, ball = ball, stroke = stroke, hash = hash,
      cloud = cloud, haze = haze, pine = pine, stars = stars, ripples = ripples,
      tone = function(tone, alpha) shade(paper, tone, alpha) end,
    }
    b.broadleaf = broadleaf(b)
    return b
  end

  return { new = new, poly = poly }
end
