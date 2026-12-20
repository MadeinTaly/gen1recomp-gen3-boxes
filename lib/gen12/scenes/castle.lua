-- CASTLE
return function(mod, lib)
  local poly = lib("gen12/brushes").poly

  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, hash, rect, stroke = b.ball, b.hash, b.rect, b.stroke
    local tone, wave = b.tone, b.wave

    rect(3, 1, 0, 0, w, h)
    for row = 0, math.ceil(h / 12) do
      for col = -1, math.ceil(w / 26) do
        local x, y = col * 26 + row % 2 * 13, row * 12
        rect(4, 0.4, x, y, 26, 12)
        rect(2, 0.12 + hash(col, row) % 5 * 0.045, x + 1, y + 1, 24, 10)
        rect(1, 0.10, x + 2, y + 1, 22, 1)
      end
    end
    -- A deep stone arch, moonlit landscape and foreground flagstones.
    local cx, radius = w * 0.57, math.max(10, math.min(26, w * 0.22))
    local top, bottom = h * 0.20, h * 0.70
    for x = cx - radius - 5, cx + radius + 5 do
      local dx = (x - cx) / (radius + 5)
      local y = top + radius - math.sqrt(math.max(0, 1 - dx * dx)) * (radius + 5)
      rect(4, 0.95, x, y, 1, bottom - y + 4)
    end
    for x = cx - radius, cx + radius do
      local dx = (x - cx) / radius
      local y = top + radius - math.sqrt(math.max(0, 1 - dx * dx)) * radius
      rect(2, 0.95, x, y, 1, bottom - y)
    end
    for stone = 0, 8 do
      local angle = math.pi + stone / 8 * math.pi
      stroke(2, 0.7, cx + math.cos(angle) * (radius + 4),
        top + radius + math.sin(angle) * (radius + 4),
        cx + math.cos(angle) * (radius + 1),
        top + radius + math.sin(angle) * (radius + 1), 2)
    end
    ball(1, 0.9, cx + radius * 0.37, top + radius * 0.93, 6)
    for x = cx - radius, cx + radius do
      local y = bottom - 10 - math.sin((x - cx) / 12) * 4
      rect(3, 0.9, x, y, 1, bottom - y)
    end
    rect(4, 0.95, cx - 1, top, 2, bottom - top)
    rect(4, 0.9, cx - radius, bottom - 18, radius * 2, 2)
    rect(2, 0.9, cx - radius - 6, bottom + 2, radius * 2 + 12, 4)
    for side = 0, 1 do
      local x = cx + (side == 0 and -radius - 7 or radius + 4)
      for y = top + radius, bottom, 9 do rect(2, 0.55, x, y, 3, 7) end
    end
    local floorY = math.floor(h * 0.85)
    rect(4, 0.55, 0, floorY, w, h - floorY)
    for y = floorY + 2, h, 7 do
      rect(2, 0.3, 0, y, w, 1)
      for x = 0, w, 32 do rect(4, 0.45, x + ((y - floorY) % 2) * 16, y, 1, 7) end
    end
    tone(1, 0.07)
    poly("fill", cx - radius + 4, floorY, cx + radius - 4, floorY,
      cx + radius + 15, h, cx - radius - 15, h)
    for side = 0, 1 do
      local x, y = w * (side == 0 and 0.13 or 0.88), h * 0.52
      local bannerTop = h * 0.13
      rect(4, 0.9, x - 7, bannerTop, 14, h * 0.22)
      rect(2, 0.6, x - 7, bannerTop, 2, h * 0.22)
      rect(2, 0.6, x + 5, bannerTop, 2, h * 0.22)
      rect(2, 0.95, x - 9, bannerTop - 2, 18, 2)
      tone(1, 0.55)
      poly("fill", x, bannerTop + 8, x + 3, bannerTop + 12,
        x, bannerTop + 16, x - 3, bannerTop + 12)
      local flick = wave(13, side / 3) + wave(21, side / 7) * 0.4
      ball(1, 0.035 + flick * 0.008, x, y - 3, 22)
      ball(1, 0.07 + flick * 0.01, x, y - 3, 13)
      ball(1, 0.08 + flick * 0.01, x, y - 3, 7)
      rect(4, 1, x - 2, y + 2, 4, 12)
      rect(4, 1, x - 4, y + 2, 8, 3)
      for dy = 0, 10 do
        local width = math.max(1, 5 - dy * 0.45)
        rect(2, 1, x - width / 2 + math.floor(flick * dy / 12), y - dy, width, 1)
        if dy < 6 then rect(1, 1, x, y - dy, 2, 1) end
      end
    end
    for i = 0, 5 do
      local age = (phase * 2 + i / 6) % 1
      rect(1, 0.3 * math.sin(age * math.pi), cx - radius + hash(i, 1) % (radius * 2), bottom + age * 15, 1, 1)
    end
  end
end
