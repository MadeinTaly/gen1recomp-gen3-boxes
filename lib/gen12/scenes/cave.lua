-- CAVE
return function(mod, lib)
  local poly = lib("gen12/brushes").poly

  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, hash, rect, ripples = b.ball, b.hash, b.rect, b.ripples
    local stroke, tone, wave = b.stroke, b.tone, b.wave

    rect(4, 0.88, 0, 0, w, h)
    local lake = math.floor(h * 0.74)
    -- Receding vaults frame the pale opening and its reflection.
    for rank = 0, 2 do
      local cx, top = w * 0.59, 16 + rank * 9
      local radius = math.max(8, w * (0.43 - rank * 0.10))
      for x = math.max(0, cx - radius), math.min(w, cx + radius), 2 do
        local dx = (x - cx) / radius
        local y = top + (1 - math.sqrt(math.max(0, 1 - dx * dx))) * h * 0.48
          + math.floor(math.sin(x / 7 + rank) * 2)
        rect(rank == 0 and 3 or 2, 0.38 + rank * 0.13, x, y, 2, lake - y + 8)
        rect(2, 0.28, x, y, 2, 2)
      end
    end
    for i = 0, 19 do
      local x = hash(i, 6) % w
      local y = 20 + hash(i, 8) % math.max(1, lake - 25)
      if x < w * 0.45 or x > w * 0.72 then
        rect(3, 0.18, x, y, 6 + i % 7, 1)
        rect(1, 0.07, x + 2, y - 1, 4 + i % 5, 1)
      end
    end
    local fallsX, fallsTop = math.floor(w * 0.60), math.floor(h * 0.28)
    rect(1, 0.13, fallsX - 6, fallsTop, 13, lake - fallsTop)
    rect(1, 0.3, fallsX - 2, fallsTop, 5, lake - fallsTop)
    for i = 0, 8 do
      local y = fallsTop + (phase * 8 + i / 9) % 1 * math.max(1, lake - fallsTop - 4)
      rect(1, 0.35, fallsX - 3 + i % 3 * 3, y, 1, 4)
    end
    rect(3, 0.9, 0, lake, w, h - lake)
    for i = 0, 3 do
      local age = (phase * 4 + i / 4) % 1
      rect(1, (1 - age) * 0.2, fallsX - age * 16, lake + age * 5, age * 32 + 2, 1)
    end
    for y = lake + 2, h, 3 do
      local width = (h - y) / math.max(1, h - lake) * w * 0.43
      rect(1, 0.25, w * 0.59 - width / 2 + wave(3, y / 19) * 3, y, width, 1)
    end
    for side = 0, 1 do
      local x = side == 0 and 0 or w - 18
      rect(4, 0.82, x, 0, 18, h)
      for i = 0, 8 do
        local y, width = i * h / 9, 14 + hash(i, side) % 12
        rect(3, 0.3, side == 0 and 0 or w - width, y, width, 3)
      end
    end
    for i = 0, math.ceil(w / 23) do
      local x, len = i * 23 + 3, 10 + hash(i, 2) % 20
      for dy = 0, len do rect(4, 0.9, x - (len - dy) / 5, dy, (len - dy) * 0.4 + 1, 1) end
    end
    for cluster = 0, 2 do
      local x = (cluster == 1 and w * 0.85 or w * (0.12 + cluster * 0.15))
      local base = h - 5 - cluster % 2 * 8
      ball(1, 0.04 + 0.03 * wave(2, cluster / 3), x, base - 9, 19)
      for k = -1, 1 do
        local tall, cx = 11 + (k + cluster * 2) % 3 * 6, x + k * 6
        tone(2, 0.95)
        poly("fill", cx - 3, base, cx - 3, base - tall + 5, cx, base - tall, cx + 3, base - tall + 5, cx + 3, base)
        stroke(1, 0.6 + wave(2, cluster / 3) * 0.2, cx, base - tall + 2, cx, base - 1, 1)
        stroke(3, 0.7, cx + 2, base - tall + 5, cx + 2, base, 1)
      end
    end
    for i = 0, 2 do
      local x, age = w * (0.3 + i * 0.19), (phase * 8 + i / 3) % 1
      if age < 0.8 then
        rect(1, 0.5, x, 24 + age / 0.8 * math.max(1, lake - 26), 1, 3)
      else
        local r = (age - 0.8) * 30
        rect(1, 0.5 * (1 - (age - 0.8) * 5), x - r, lake + 2, r * 2 + 1, 1)
      end
    end
    ripples(lake + 3, h, 1, 0.2, 12)
  end
end
