-- STORM
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local cloud, hash, rect, ripples = b.cloud, b.hash, b.rect, b.ripples
    local stroke = b.stroke

    local water = math.floor(h * 0.75)
    rect(3, 0.52, 0, 0, w, h)
    for rank = 0, 1 do
      local span = w + 90
      for i = 0, math.ceil(w / 50) + 1 do
        local x = (i * span / (math.ceil(w / 50) + 2) - phase * span * (rank + 1)) % span - 60
        cloud(x, 11 + rank * 18, 5, rank == 0 and 4 or 3, rank == 0 and 0.45 or 0.95)
      end
    end
    for x = 0, w, 2 do
      local y = water - 12 + math.sin(x / 24) * 6
      rect(3, 0.75, x, y, 2, water - y)
    end
    rect(4, 0.5, 0, water, w, h - water)
    ripples(water, h, 2, 0.4, 35)
    -- Brief distant lightning, twice per loop; no whole-screen strobe.
    local flash = (phase * 2 + 0.23) % 1
    if flash < 0.012 or (flash > 0.018 and flash < 0.023) then
      local x, y = w * 0.72, h * 0.22
      stroke(1, 0.95, x, y, x - 7, y + 14, 2)
      stroke(1, 0.95, x - 7, y + 14, x + 1, y + 13, 2)
      stroke(1, 0.95, x + 1, y + 13, x - 10, y + 33, 1)
      rect(1, 0.08, 0, h * 0.3, w, h * 0.4)
    end
    for depth = 1, 2 do
      for i = 0, math.floor(w * h / 650) do
        local age = (phase * (12 + depth * 6) + i * 0.137) % 1
        local y = age * (h + 16) - 8
        local x = (hash(i, depth) - age * 24) % (w + 12) - 6
        stroke(1, 0.13 + depth * 0.12, x, y, x - 2, y + 3 + depth * 2, 1)
      end
    end
    for i = 0, 13 do
      local age = (phase * 12 + i * 0.17) % 1
      if age < 0.35 then
        local x, y = hash(i, 2) % w, water + hash(i, 3) % math.max(1, h - water)
        rect(1, (0.35 - age) * 0.9, x - age * 8, y, 1 + age * 16, 1)
      end
    end
    for x = 0, w, 2 do
      local y = h - 7 + math.sin(x / 17) * 4
      rect(4, 1, x, y, 2, h - y)
    end
    for i = 0, math.ceil(w / 38) do
      local x = i * 38 + 4
      stroke(4, 0.9, x, h, x + 4, h - 16, 1)
      stroke(4, 0.9, x + 3, h - 7, x + 10, h - 15, 1)
    end
  end
end
