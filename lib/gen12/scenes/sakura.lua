-- SAKURA
return function(mod, lib)
  return function(b)
    local w, h, phase, ink, leaf = b.w, b.h, b.phase, b.ink, b.leaf
    local light = b.light
    local ball, broadleaf, hash, rect = b.ball, b.broadleaf, b.hash, b.rect
    local ripples, wave = b.ripples, b.wave

    local water = math.floor(h * 0.65)
    rect(2, 0.25, 0, 0, w, water)
    ball(light, 0.9, w * 0.69, h * 0.30, 16)
    for x = 0, w, 2 do
      local y = water - 7 - math.sin(x / 32) * 5
      rect(3, 0.28, x, y, 2, water - y)
    end
    rect(3, 0.5, 0, water, w, h - water)
    for y = water + 3, h, 4 do
      local width = 15 + (y - water) * 0.3
      rect(light, 0.45, w * 0.69 - width / 2 + wave(3, y / 22) * 3, y, width, 1)
    end
    ripples(water + 2, h, light, 0.35, 22)
    -- The tree grows from the near bank; distant crowns soften the far shore.
    for i = 0, math.ceil(w / 65) do
      broadleaf(i * 65 + 18, water - 1, h / 144 * 0.3,
        i % 2 == 0 and -1 or 1, true, 0.18)
    end
    for x = 0, w, 2 do
      local y = h - 7 + math.sin(x / 24) * 3
      rect(ink, 0.65, x, y, 2, h - y)
      rect(leaf, 0.8, x, y, 2, 2)
    end
    local treeSize = math.max(0.4, math.min(w / 160, h / 144))
    broadleaf(w * 0.26, h - 5, treeSize * 1.06, 1, true, 1)
    for i = 0, 19 do
      local age = (phase * (2 + i % 2) + i * 0.173) % 1
      local y = age * (h + 12) - 6
      local x = (hash(i, 7) + age * 28 + wave(3, i / 7) * 4) % w
      rect(leaf, 0.95, x, y, 2, 1 + i % 2)
      rect(light, 0.65, x, y, 1, 1)
    end
  end
end
