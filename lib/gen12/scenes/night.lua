-- NIGHT
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, haze, pine, rect = b.ball, b.haze, b.pine, b.rect
    local ripples, stars, stroke, wave = b.ripples, b.stars, b.stroke, b.wave

    local water = math.floor(h * 0.69)
    haze(2, water, 0, 0.3)
    stars(math.floor(w * water / 230), water - 12, 4)
    local mx, my = w * 0.28, h * 0.22
    ball(4, 0.045, mx, my, 23)
    ball(4, 0.06, mx, my, 18)
    ball(4, 0.95, mx, my, 11)
    ball(2, 0.25, mx - 3, my + 3, 3)
    ball(2, 0.2, mx + 4, my - 4, 2)
    for rank = 0, 1 do
      for x = 0, w, 2 do
        local y = water - 9 + rank * 9 - math.abs(math.sin(x / 38 + rank * 1.8)) * (19 - rank * 4)
        rect(rank == 0 and 2 or 1, 1, x, y, 2, water - y)
      end
    end
    rect(2, 0.5, 0, water, w, h - water)
    for y = water + 3, h - 5, 3 do
      local depth = (y - water) / math.max(1, h - water)
      local width = 4 + depth * 24
      rect(4, 0.35 * (1 - depth * 0.6), mx - width / 2 + wave(3, y / 17) * 3, y, width, 1)
    end
    ripples(water + 2, h, 3, 0.28, 20)
    for i = 0, math.ceil(w / 19) do
      if i % 7 < 2 or i * 19 > w * 0.83 then pine(i * 19, h - 2, 5 + i % 3, 1, 1) end
    end
    local shooting = (phase * 2 + 0.18) % 1
    if shooting < 0.075 then
      local x, y = w * 0.60 + shooting * 230, h * 0.10 + shooting * 120
      stroke(4, 0.45, x - 7, y - 4, x, y, 1)
      rect(4, 0.9, x, y, 1, 1)
    end
  end
end
