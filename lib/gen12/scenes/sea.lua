-- SEA
return function(mod, lib)
  local poly = lib("gen12/brushes").poly

  return function(b)
    local w, h, phase, tau = b.w, b.h, b.phase, b.tau
    local ball, hash, haze, rect = b.ball, b.hash, b.haze, b.rect
    local stroke, tone, wave = b.stroke, b.tone, b.wave

    -- A reef frames the open water; distant fish stay small and low contrast.
    haze(3, h, 0.09, 0.64)
    for i = 0, math.ceil(w / 54) do
      local x = i * 54 - 22 + wave(1, i * 0.12) * 5
      tone(1, 0.13)
      poly("fill", x, 0, x + 7, 0, x + 42, h, x + 19, h)
    end
    for x = 0, w, 4 do
      local y = 5 + math.floor(math.sin(x / 17 + phase * tau * 2) * 2)
      rect(1, 0.72, x, y, 4, 2)
      rect(2, 0.65, x, y + 4, 4, 2)
    end
    for rank = 0, 1 do
      for x = 0, w, 2 do
        local y = h - 18 + rank * 9 + math.sin(x / 21 + rank * 2) * 5
        rect(rank == 0 and 3 or 4, rank == 0 and 0.65 or 0.8, x, y, 2, h - y)
      end
    end
    for i = 0, math.ceil(w / 23) do
      local x, base = i * 23 + 5, h - 8 - i % 3
      for branch = -1, 1 do
        local tall = 15 + hash(i + branch, 2) % 16
        for dy = 0, tall, 3 do
          local bend = wave(3, i * 0.17 + dy / 100) * dy / 12
          rect(3, 0.85, x + branch * 3 + bend, base - dy, 2, 4)
          if dy % 9 == 0 then rect(2, 0.7, x + branch * 3 + bend - 2, base - dy, 3, 1) end
        end
      end
      if i % 2 == 0 then
        ball(2, 1, x + 10, base, 5)
        for arm = -2, 2 do
          stroke(2, 0.95, x + 10, base, x + 10 + arm * 3, base - 10 + math.abs(arm) * 2, 2)
        end
        rect(1, 0.8, x + 8, base - 3, 3, 1)
      end
    end
    for i = 0, 10 do
      local x = (phase * (w + 32) * (1 + i % 2) + i * 47) % (w + 32) - 16
      local y = h * (0.26 + (i % 4) * 0.12) + wave(3, i / 7) * 2
      local s = i % 4 == 0 and 2 or 1
      rect(3, 0.85, x, y, 5 * s, 2 * s)
      rect(3, 0.85, x + s, y - s, 3 * s, 4 * s)
      stroke(3, 0.85, x, y + s, x - 2 * s, y - s, s)
      stroke(3, 0.85, x, y + s, x - 2 * s, y + 3 * s, s)
      rect(1, 0.9, x + 4 * s, y, 1, 1)
    end
    local jx, jy = w * 0.77 + wave(1) * 4, h * 0.40 + wave(2) * 7
    for dy = -6, 0 do
      local half = math.floor(math.sqrt(36 - dy * dy))
      rect(1, 0.5, jx - half, jy + dy, half * 2, 1)
    end
    rect(1, 0.8, jx - 6, jy, 12, 1)
    for k = -2, 2 do
      for dy = 1, 10 do
        rect(2, 0.75, jx + k * 2 + wave(4, k / 7 + dy / 25), jy + dy, 1, 1)
      end
    end
    for i = 0, 11 do
      local y = h + 4 - (phase * (h + 12) * (2 + i % 2) + i * 29) % (h + 12)
      rect(1, 0.65, hash(i, 1) % w + wave(2, i / 5) * 2, y, 1, 2)
    end
  end
end
