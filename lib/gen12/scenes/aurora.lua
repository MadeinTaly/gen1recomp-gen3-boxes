-- AURORA
return function(mod, lib)
  return function(b)
    local w, h, phase, tau = b.w, b.h, b.phase, b.tau
    local pine, rect, stars = b.pine, b.rect, b.stars

    local snow = math.floor(h * 0.8)
    stars(math.floor(w * snow / 270), snow, 4)
    for band = 0, 2 do
      for x = 0, w, 2 do
        local bend = math.sin(x / 39 + phase * tau + band * 1.5)
        local bottom = h * (0.25 + band * 0.11) + bend * 13
        local height = 17 + 9 * math.sin(x / 23 + phase * tau * 2 + band)^2
        for dy = 0, height, 2 do
          local fade = (1 - dy / height)^2
          rect(3 + (band % 2), fade * (0.22 + 0.12 * math.sin(x / 9 + band)^2), x, bottom - dy, 2, 2)
        end
        rect(3, 0.3, x, bottom, 2, 1)
      end
    end
    for rank = 0, 1 do
      for x = 0, w, 2 do
        local peak = math.abs(math.sin(x / 39 + rank * 2)) * (13 + rank * 6)
        local y = snow + rank * 10 - peak
        rect(rank == 0 and 2 or 1, 1, x, y, 2, h - y)
        if rank == 0 and peak > 10 then rect(4, 0.55, x, y, 2, 2) end
      end
    end
    for x = 0, w, 2 do
      local y = h - 10 + math.sin(x / 40) * 4
      rect(2, 1, x, y, 2, h - y)
      rect(3, 0.25, x, y, 2, 1)
    end
    for i = 0, math.ceil(w / 31) do pine(i * 31 + 6, h, 4 + i % 2, 1, 1) end
  end
end
