-- CITY
return function(mod, lib)
  return function(b)
    local w, h = b.w, b.h
    local ball, hash, haze, rect = b.ball, b.hash, b.haze, b.rect
    local ripples, stars, stroke, wave = b.ripples, b.stars, b.stroke, b.wave

    local bank = math.floor(h * 0.75)
    rect(4, 1, 0, 0, w, h)
    haze(3, bank, 0.12, 0.85)
    ball(1, 0.95, w * 0.77, h * 0.18, 10)
    ball(2, 0.6, w * 0.79, h * 0.16, 3)
    stars(math.floor(w / 7), bank * 0.55, 1)
    -- Each building owns a slot wider than its facade; no per-building wrapping.
    for rank = 0, 1 do
      local pitch = rank == 0 and 30 or 40
      local base = bank - (rank == 0 and 6 or 0)
      for i = -1, math.ceil(w / pitch) do
        local x = i * pitch + (rank == 0 and 13 or 2)
        local bw = pitch - 10 - hash(i, rank + 1) % 5
        local bh = (rank == 0 and 25 or 19) + hash(i, rank + 5) % (rank == 0 and 32 or 33)
        local tone = rank == 0 and 3 or 4
        rect(tone, rank == 0 and 0.5 or 0.86, x, base - bh, bw, bh)
        rect(2, rank == 0 and 0.35 or 0.65, x + 1, base - bh + 1, 2, bh - 1)
        rect(tone, 0.75, x + 4, base - bh - 3, bw - 8, 3)
        if i % 3 == 0 then stroke(tone, 0.8, x + bw / 2, base - bh - 10, x + bw / 2, base - bh - 3, 1) end
        for row = 0, math.floor((bh - 9) / 8) do
          for col = 0, math.floor((bw - 7) / 6) do
            local on = hash(i * 17 + row * 3 + col, rank + 3) % 5 > 0
            local alpha = on and (0.45 + 0.18 * wave(1, i * 0.13 + row / 7)) or 0.12
            rect(1, alpha, x + 4 + col * 6, base - bh + 6 + row * 8, 2, 3)
          end
        end
      end
    end
    rect(4, 1, 0, bank, w, 7)
    rect(2, 0.8, 0, bank, w, 1)
    for i = 0, math.ceil(w / 49) do
      local x = 14 + i * 49
      rect(4, 1, x, bank - 12, 1, 12)
      rect(4, 1, x - 2, bank - 12, 5, 1)
      ball(1, 0.12, x, bank - 10, 5)
      rect(1, 0.95, x - 1, bank - 11, 3, 2)
    end
    rect(3, 0.75, 0, bank + 7, w, h - bank - 7)
    for i = 0, math.ceil(w / 20) do
      for row = 0, 5 do
        local length = 3 + hash(i + row, 3) % 10
        rect(1, 0.32 - row * 0.035, i * 20 + wave(3, row / 8) * 3, bank + 10 + row * 4, length, 1)
      end
    end
    ripples(bank + 8, h, 2, 0.45, 14)
  end
end
