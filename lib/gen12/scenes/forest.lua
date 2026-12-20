-- FOREST
return function(mod, lib)
  return function(b)
    local w, h, ink, leaf, light = b.w, b.h, b.ink, b.leaf, b.light
    local ball, broadleaf, hash, rect = b.ball, b.broadleaf, b.hash, b.rect
    local stroke, wave = b.stroke, b.wave

    local floorY = math.floor(h * 0.66)
    rect(2, 0.25, 0, 0, w, h)
    ball(light, 0.75, w * 0.66, h * 0.25, 23)
    for i = 0, math.ceil(w / 38) do
      local x = i * 38 + hash(i, 1) % 9
      broadleaf(x, floorY + 3, h / 144 * (0.42 + i % 2 * 0.06),
        i % 2 == 0 and 1 or -1, false, 0.24)
    end
    for x = 0, w, 2 do
      local y = floorY + math.sin(x / 28) * 5
      rect(3, 0.42, x, y, 2, h - y)
    end
    -- The winding stream gives the clearing a quiet centre.
    for y = floorY, h do
      local depth = (y - floorY) / math.max(1, h - floorY)
      local cx = w * 0.55 + math.sin(depth * 4) * w * 0.12
      local width = 3 + depth * depth * w * 0.42
      rect(2, 0.95, cx - width / 2 - 2, y, width + 4, 1)
      rect(light, 0.75, cx - width / 2, y, width, 1)
      if y % 7 == 0 then rect(3, 0.35, cx - width / 3 + wave(2, y / 20) * 2, y, width / 2, 1) end
    end
    local treeSize = math.max(0.4, math.min(w / 160, h / 144))
    broadleaf(w * 0.09, h * 0.92, treeSize, 1, false, 1)
    broadleaf(w * 0.97, h * 0.98, treeSize * 1.13, -1, false, 1)
    for i = 0, math.ceil(w / 9) do
      local x = i * 9 + hash(i, 4) % 4
      local y = h - 6 - hash(i, 3) % 13
      if x < w * 0.32 or x > w * 0.74 then
        stroke(ink, 0.6, x, y + 4, x - 2, y, 1)
        stroke(ink, 0.6, x, y + 4, x + 3, y - 2, 1)
        if i % 3 == 0 then
          rect(leaf, 1, x + 1, y - 1, 4, 2)
          rect(light, 1, x + 2, y - 2, 2, 1)
        end
      end
    end
    for i = 0, 7 do
      local x, y = hash(i, 6) % w + wave(1, i / 5) * 3, h * 0.35 + hash(i, 8) % math.max(1, h * 0.45)
      ball(light, 0.08 + 0.08 * wave(3, i / 7), x, y, 3)
      rect(light, 0.5 + 0.4 * wave(3, i / 7), x, y, 1, 1)
    end
  end
end
