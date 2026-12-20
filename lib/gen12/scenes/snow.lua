-- SNOW
return function(mod, lib)
  local poly = lib("gen12/brushes").poly

  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, hash, pine, rect = b.ball, b.hash, b.pine, b.rect
    local stroke, tone, wave = b.stroke, b.tone, b.wave

    local horizon = math.floor(h * 0.59)
    rect(2, 0.65, 0, 0, w, h)
    ball(1, 0.8, w * 0.72, h * 0.22, 12)
    for rank = 0, 1 do
      for x = 0, w, 2 do
        local y = horizon - 13 + rank * 14 + math.sin(x / 34 + rank * 2) * 8
        rect(rank == 0 and 3 or 1, rank == 0 and 0.32 or 0.95, x, y, 2, h - y)
      end
    end
    for i = 0, math.ceil(w / 17) do
      pine(i * 17 + 4, horizon + 5 + i % 3 * 3, 3 + i % 2, 3, 0.5)
      pine(i * 17 + 3, horizon + 2 + i % 3 * 3, 2 + i % 2, 1, 0.9)
    end
    -- Finite walls and generous slots leave snow between every cottage.
    for rank = 0, 1 do
      local pitch = rank == 0 and 58 or 82
      local bw = rank == 0 and 22 or 32
      local bh = rank == 0 and 14 or 21
      local base = math.floor(h * (rank == 0 and 0.70 or 0.88))
      for i = -1, math.ceil(w / pitch) do
        local x = i * pitch + (rank == 0 and 9 or 37)
        local eave, peak = base - bh, base - bh - math.floor(bw * 0.42)
        rect(3, 0.22, x - 4, base + 1, bw + 13, 3)
        rect(3, 0.92, x, eave, bw, bh)
        rect(4, 0.55, x + bw - 6, eave, 6, bh)
        tone(4, 0.9)
        poly("fill", x - 3, eave, x + bw / 2, peak, x + bw + 3, eave)
        stroke(1, 1, x - 3, eave - 1, x + bw / 2, peak - 2, 3)
        stroke(1, 1, x + bw / 2, peak - 2, x + bw + 2, eave - 1, 3)
        rect(1, 1, x - 2, eave, bw + 4, 2)
        rect(4, 0.8, x + bw - 9, peak + 2, 4, 7)
        rect(1, 1, x + bw - 10, peak + 1, 6, 2)
        for col = 0, 1 do
          local wx = x + 4 + col * (bw - 11)
          rect(4, 0.8, wx - 1, eave + 5, 5, 6)
          rect(1, 0.82 + 0.12 * wave(2, i / 7), wx, eave + 6, 3, 4)
        end
        rect(4, 0.8, x + bw / 2 - 2, base - 8, 4, 8)
        rect(1, 1, x - 2, base - 1, bw + 4, 2)
        for k = 0, 3 do
          local age = (phase * 8 + k / 4 + i * 0.13) % 1
          ball(1, (1 - age) * 0.38, x + bw - 7 + age * 9, peak - age * 19, 1 + age * 3)
        end
      end
    end
    for i = 0, math.ceil(w / 67) do
      pine(i * 67 + 8, h - 2, 5, 4, 0.7)
      pine(i * 67 + 7, h - 5, 4, 1, 0.94)
    end
    for depth = 1, 2 do
      for i = 0, math.floor(w * h / 850) do
        local y = (phase * (h + 10) * (depth + 2) + hash(i, depth)) % (h + 10) - 5
        local x = (hash(i, depth + 5) + wave(2, i / 7) * 4) % w
        rect(1, depth == 1 and 0.45 or 0.9, x, y, depth, depth)
      end
    end
  end
end
