-- DESERT
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, hash, haze, rect = b.ball, b.hash, b.haze, b.rect
    local stroke, wave = b.stroke, b.wave

    local horizon = math.floor(h * 0.46)
    haze(2, horizon, 0.1, 0.3)
    ball(2, 0.3, w * 0.72, horizon - 15, 24)
    ball(1, 1, w * 0.72, horizon - 15, 16)
    for rank = 0, 3 do
      local base = horizon + rank * (h - horizon) / 4
      for x = 0, w, 2 do
        local y = base + math.sin(x / (43 - rank * 5) + rank * 2) * (7 + rank * 3)
        rect(rank < 2 and 2 or 3, 0.7 + rank * 0.08, x, y, 2, h - y)
        rect(1, 0.6 - rank * 0.09, x, y, 2, 1)
        if rank > 1 and x % 8 == 0 then rect(4, 0.14, x, y + 6, 5, 1) end
      end
    end
    for i = 0, math.ceil(w / 78) do
      local x, y = i * 78 + 17, h * 0.76 + (i % 2) * 8
      rect(4, 0.9, x, y - 21, 4, 21)
      rect(3, 0.95, x + 1, y - 20, 1, 19)
      stroke(4, 0.9, x - 5, y - 16, x - 5, y - 9, 3)
      stroke(4, 0.9, x - 5, y - 9, x, y - 9, 3)
      stroke(4, 0.9, x + 8, y - 19, x + 8, y - 12, 3)
      stroke(4, 0.9, x + 3, y - 12, x + 8, y - 12, 3)
      rect(4, 0.25, x - 1, y, 18, 2)
    end
    for i = 0, 22 do
      local x = (hash(i, 2) + phase * (w + 30) * 2) % (w + 30) - 15
      local y = horizon + hash(i, 3) % math.max(1, h - horizon)
      rect(1, 0.18 + 0.12 * wave(2, i / 7), x, y, 3 + i % 6, 1)
    end
    for i = 0, math.ceil(w / 37) do
      local x, y = i * 37 + 9, h - 6 - i % 3 * 5
      rect(4, 0.4, x, y, 5, 2)
      rect(2, 1, x, y - 1, 3, 1)
    end
  end
end
