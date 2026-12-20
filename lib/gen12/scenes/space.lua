-- SPACE
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, rect, stars, wave = b.ball, b.rect, b.stars, b.wave

    -- A broad, dim nebula and a shaded ringed planet; the centre stays quiet.
    for x = 0, w, 3 do
      local cy = h * 0.42 + math.sin(x / 43) * 13
      for band = -3, 3 do
        rect(2, 0.06 + (3 - math.abs(band)) * 0.07, x, cy + band * 7, 3, 8)
      end
    end
    stars(math.floor(w * h / 230), h, 4)
    local px, py, radius = w * 0.68, h * 0.56, math.max(9, math.min(25, h * 0.2))
    local function ring(front)
      for x = -radius * 1.8, radius * 1.8 do
        local u = x / (radius * 1.8)
        local y = -x * 0.25 + (front and 1 or -1) * math.sqrt(math.max(0, 1 - u * u)) * radius * 0.32
        rect(3, 0.8, px + x, py + y, 1, 2)
        rect(4, 0.6, px + x, py + y - 1, 1, 1)
      end
    end
    ring(false)
    ball(3, 1, px, py, radius)
    for dy = -radius, radius do
      local half = math.floor(math.sqrt(math.max(0, radius * radius - dy * dy)))
      if half > 0 then
        local band = math.sin(dy / 4 + wave(1) * 0.15)
        rect(4, 0.12 + (band + 1) * 0.10, px - half, py + dy, half * 2, 1)
        local shadow = half * (0.50 + dy / radius * 0.2)
        rect(2, 0.8, px + half - shadow, py + dy, shadow, 1)
        rect(1, 0.55, px + half - shadow / 2, py + dy, shadow / 2, 1)
      end
    end
    ring(true)
    ball(2, 1, w * 0.18, h * 0.22, 7)
    ball(3, 0.8, w * 0.18 - 2, h * 0.22 - 2, 4)
    local comet = (phase + 0.2) % 1
    if comet < 0.15 then
      local x, y = w * 0.1 + comet * w * 4, h * 0.08 + comet * h
      for k = 0, 9 do rect(4, (1 - k / 10) * 0.65, x - k * 2, y - k, 2, 1) end
    end
  end
end
