-- TRAIN
return function(mod, lib)
  local poly = lib("gen12/brushes").poly

  return function(b)
    local w, h, phase, tau = b.w, b.h, b.phase, b.tau
    local ball, pine, rect, tone = b.ball, b.pine, b.rect, b.tone

    local sill = math.floor(h * 0.86)
    rect(2, 0.28, 0, 0, w, sill)
    ball(1, 0.95, w * 0.76, h * 0.23, 11)
    -- Each layer translates as one periodic landscape, preserving spacing.
    for rank = 0, 2 do
      local period = rank == 0 and 240 or (rank == 1 and 180 or 128)
      local drift = phase * period * (rank + 1)
      for x = 0, w, 2 do
        local u = (x + drift) / period * tau
        local peak = (math.cos(u) * 0.5 + 0.5) * (rank == 0 and 24 or 13)
        local y = h * (0.57 + rank * 0.10) - peak - math.abs(math.sin(u * 2)) * 5
        rect(rank == 0 and 3 or 2 + rank % 2, 0.40 + rank * 0.2, x, y, 2, sill - y)
        if rank == 0 and peak > 19 then rect(1, 0.8, x, y, 2, 3) end
      end
    end
    local spacing, drift = 112, phase * 112 * 6
    for i = -1, math.ceil(w / spacing) + 1 do
      local x = i * spacing - drift % spacing
      local y = h * 0.72
      rect(3, 0.9, x + 28, y - 12, 20, 12)
      tone(4, 0.75)
      poly("fill", x + 25, y - 12, x + 38, y - 21, x + 51, y - 12)
      rect(1, 0.9, x + 31, y - 9, 3, 3)
      rect(4, 0.75, x + 40, y - 8, 4, 8)
      pine(x + 68, y + 4, 4, 3, 0.8)
    end
    for i = -1, math.ceil(w / 20) + 1 do
      local x = i * 20 - (phase * 20 * 48) % 20
      rect(4, 0.6, x, sill - 10, 2, 10)
    end
    rect(3, 0.95, 0, sill - 7, w, 2)
    local poleSpace = 144
    local offset = math.floor(phase * poleSpace * 12) % poleSpace
    for i = -1, math.ceil(w / poleSpace) + 1 do
      local x = i * poleSpace - offset
      for dx = 0, poleSpace, 2 do
        local sag = math.sin(dx / poleSpace * math.pi) * 8
        rect(4, 0.6, x + dx, 15 + sag, 2, 1)
      end
      rect(4, 0.95, x, 9, 3, sill - 9)
      rect(4, 0.95, x - 5, 13, 13, 2)
      rect(2, 0.9, x - 4, 11, 2, 2)
      rect(2, 0.9, x + 6, 11, 2, 2)
    end
    rect(4, 1, 0, sill, w, h - sill)
    rect(3, 1, 0, sill, w, 3)
    rect(2, 0.8, 0, sill + 3, w, 1)
    rect(4, 1, 0, 0, w, 5)
    rect(3, 0.9, 0, 5, w, 2)
    tone(1, 0.1)
    poly("fill", w * 0.12, 7, w * 0.20, 7, w * 0.42, sill, w * 0.34, sill)
  end
end
