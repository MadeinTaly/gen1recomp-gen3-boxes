-- SKY
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, cloud, haze, rect = b.ball, b.cloud, b.haze, b.rect
    local stroke, wave = b.stroke, b.wave

    haze(3, h, 0.38, 0.02)
    ball(1, 0.25, w * 0.73, h * 0.23, 23)
    ball(1, 1, w * 0.73, h * 0.23, 13)
    for rank = 0, 2 do
      local span, size = w + 110, 3 + rank * 2
      for i = 0, math.ceil(w / 90) + 1 do
        local x = (i * span / (math.ceil(w / 90) + 2) + phase * span * (rank + 1)) % span - 80
        local y = h * (0.48 + rank * 0.2) + i % 2 * 8
        cloud(x, y + 3, size, 3, 0.22 + rank * 0.09)
        cloud(x - 2, y, size, 1, 0.95)
        rect(2, 0.55, x + size * 2, y + size, size * 6, 2)
        rect(2, 0.35, x + size * 4, y + size * 2 - 1, size * 5, 1)
      end
    end
    for i = 0, 4 do
      local x = (phase * (w + 20) + i * 19) % (w + 20) - 10
      local y = h * 0.36 + (i % 3) * 4
      local wing = wave(12, i / 5) > 0 and -2 or 1
      stroke(4, 0.6, x - 2, y + wing, x, y, 1)
      stroke(4, 0.6, x, y, x + 2, y + wing, 1)
    end
  end
end
