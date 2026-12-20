-- VOLCANO
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local ball, hash, haze, rect = b.ball, b.hash, b.haze, b.rect
    local ripples, wave = b.ripples, b.wave

    local floorY = math.floor(h * 0.78)
    haze(2, floorY, 0.06, 0.64)
    local vx, crater = w * 0.62, h * 0.36
    for i = 0, 6 do
      local age = (phase * 2 + i / 7) % 1
      local x, y = vx + age * 20 + wave(1, i / 9) * 2, crater - age * h * 0.4
      ball(2, (1 - age) * 0.32, x, y, 6 + age * 12)
    end
    for x = 0, w, 2 do
      local distance = math.abs(x - vx)
      local y = crater + math.max(0, distance - 9) * 0.62 + math.sin(x / 8) * 2
      rect(1, 1, x, y, 2, floorY - y + 10)
      if distance < 11 then rect(3, 0.95, x, y, 2, 3) end
    end
    -- A branching lava flow joins the crater to the foreground pool.
    for y = math.floor(crater) + 3, floorY do
      local depth = (y - crater) / math.max(1, floorY - crater)
      local x = vx - depth * 21 + math.sin(depth * 9) * 4
      rect(2, 1, x - 3, y, 8 + depth * 7, 1)
      rect(3, 0.95, x - 1, y, 4 + depth * 4, 1)
      rect(4, 0.5 + 0.2 * wave(3, depth), x, y, 1 + depth * 2, 1)
    end
    rect(3, 1, 0, floorY, w, h - floorY)
    ripples(floorY, h, 4, 0.65, 30)
    for x = 0, w, 2 do
      local y = h - 6 - (math.sin(x / 17) + 1) * 4
      rect(1, 1, x, y, 2, h - y)
      rect(2, 1, x, y, 2, 2)
    end
    for i = 0, 24 do
      local age = (phase * (2 + i % 3) + i * 0.173) % 1
      local x = (hash(i, 5) + age * 15) % w
      local y = floorY - age * (floorY + 5)
      rect(4, (1 - age) * 0.85, x, y, 1, i % 4 == 0 and 2 or 1)
    end
  end
end
