-- A broad-leaved tree, drawn as silhouettes
return function()
  -- Tree silhouettes are reusable masks, never cached colours or animation frames.
  local treeMasks, treeMaskW, treeMaskH = {}, 0, 0

  -- The foliage: broad lit planes, a broken lower edge, and a few connected leaf
  -- marks. GROUPS places the clumps as { x, y, scale }.
  local EDGE = {-14,0,-12,-4,-9,-4,-10,-8,-5,-8,-4,-12,0,-10,3,-14,
    7,-11,12,-12,11,-8,16,-6,13,-2,17,1,12,4,14,7,8,8,7,12,
    2,10,-1,13,-5,10,-10,11,-9,6,-14,5,-12,2}
  local LIT = {-12,-2,-9,-5,-9,-8,-4,-7,-3,-10,1,-8,4,-12,7,-9,
    11,-10,10,-6,14,-5,10,-2,12,1,7,1,6,5,2,3,-1,6,-4,3,-9,4,-8,0}
  local TOP = {-8,-5,-5,-7,-1,-5,2,-8,6,-7,8,-9,10,-6,6,-3,
    2,-4,0,-1,-4,-3,-8,-2}
  local FLATTER = {-15,0,-13,-3,-14,-5,-9,-5,-9,-8,-4,-7,-2,-10,
    2,-9,6,-11,8,-8,13,-8,12,-5,16,-3,14,0,16,3,11,4,12,7,
    7,7,5,10,1,9,-3,11,-6,8,-10,9,-10,5,-14,4,-12,1}
  local MARKS = {{-5,-5,0.75},{4,-6,0.8},{-8,1,0.65},{1,1,0.85},{7,4,0.7},{-3,6,0.65}}
  local GROUPS = {
    {-29,-73,1.12},{-10,-92,1.27},{14,-97,1.10},{35,-83,1.08},
    {17,-75,1.16},{-15,-73,1.20},{-35,-58,0.83},{-4,-58,0.94},{32,-63,0.94},
  }

  return function(b)
    local w, h, tone, wave = b.w, b.h, b.tone, b.wave
    local ink, shadow, leaf, light = b.ink, b.shadow, b.leaf, b.light

    local function broadleaf(x, base, size, mirror, blossom, alpha)
      if x + size * 72 < 0 or x - size * 72 > w or base < 0 or base - size * 118 > h then return end
      if treeMaskW ~= w or treeMaskH ~= h then
        treeMasks, treeMaskW, treeMaskH = {}, w, h
      end
      local stretchX, stretchY, skew = 1, 1, 0
      local function shape(colour, opacity, points, ox, oy, scale)
        local p, minY, maxY = {}, math.huge, -math.huge
        for i = 1, #points, 2 do
          local u, v = points[i] * stretchX + points[i + 1] * skew, points[i + 1] * stretchY
          p[i] = math.floor(x + ((ox or 0) + u * (scale or 1)) * size * mirror)
          p[i + 1] = math.floor(base + ((oy or 0) + v * (scale or 1)) * size)
          minY, maxY = math.min(minY, p[i + 1]), math.max(maxY, p[i + 1])
        end
        local originX, originY = p[1], p[2]
        for i = 1, #p, 2 do p[i], p[i + 1] = p[i] - originX, p[i + 1] - originY end
        local key = table.concat(p, ",")
        local mask = treeMasks[key]
        if not mask then
          mask = {}
          -- LOVE fills convex polygons only; cache the concave shape's scanlines.
          for yy = minY - originY, maxY - originY do
            local intersections = {}
            for i = 1, #p, 2 do
              local j = i + 2 > #p and 1 or i + 2
              local x1, y1, x2, y2 = p[i], p[i + 1], p[j], p[j + 1]
              if (y1 <= yy and y2 > yy) or (y2 <= yy and y1 > yy) then
                intersections[#intersections + 1] = x1 + (yy - y1) / (y2 - y1) * (x2 - x1)
              end
            end
            table.sort(intersections)
            for i = 1, #intersections - 1, 2 do
              local left, right = math.floor(intersections[i]), math.ceil(intersections[i + 1])
              local previous = mask[#mask]
              if previous and previous[1] == left and previous[3] == right - left + 1
                and previous[2] + previous[4] == yy then
                previous[4] = previous[4] + 1
              else
                mask[#mask + 1] = { left, yy, right - left + 1, 1 }
              end
            end
          end
          treeMasks[key] = mask
        end
        tone(colour, opacity * alpha)
        for _, band in ipairs(mask) do
          local left, top = math.max(0, originX + band[1]), math.max(0, originY + band[2])
          local right = math.min(math.ceil(w), originX + band[1] + band[3])
          local bottom = math.min(math.ceil(h), originY + band[2] + band[4])
          if right > left and bottom > top then
            love.graphics.rectangle("fill", left, top, right - left, bottom - top)
          end
        end
      end
      local function limb(ax, ay, bx, by, startWidth, endWidth)
        local dx, dy = bx - ax, by - ay
        local length = math.sqrt(dx * dx + dy * dy)
        local nx, ny = -dy / length, dx / length
        shape(ink, 1, {ax + nx * startWidth, ay + ny * startWidth,
          bx + nx * endWidth, by + ny * endWidth,
          bx - nx * endWidth, by - ny * endWidth,
          ax - nx * startWidth, ay - ny * startWidth})
      end
      -- Tapered forks and flared roots remain visible through the crown's gaps.
      shape(ink, 1, {-13,0,-7,-7,-5,-22,-7,-37,-4,-52,0,-70,5,-74,
        3,-51,3,-31,8,-10,15,-1,7,-3,4,-7,3,0,-2,-2,-3,-8,-7,-2})
      limb(-3,-42,-15,-59,4,2)
      limb(-15,-59,-34,-66,2,0.6)
      limb(-15,-59,-18,-84,2,0.6)
      limb(0,-57,18,-73,4,1.7)
      limb(18,-73,36,-77,1.7,0.5)
      limb(18,-73,22,-96,1.7,0.5)
      limb(-2,-64,1,-90,2.5,0.6)
      limb(3,-31,17,-49,2,0.7)
      limb(17,-49,20,-59,0.7,0.2)
      limb(17,-49,27,-55,0.7,0.2)
      shape(shadow, 0.85, {-7,-4,-3,-18,-4,-34,-2,-49,1,-60,0,-40,0,-23,4,-8,8,-3,3,-5,0,-13,-1,-2})
      shape(leaf, 0.35, {-6,-9,-4,-24,-5,-34,-3,-43,-3,-29,-2,-18,-3,-10})
      if alpha > 0.5 then
        shape(shadow, 0.8, {-1,-28,1,-36,2,-27,1,-22})
        shape(ink, 0.9, {-1,-29,0,-33,1,-28,0,-25})
      end
      for i, group in ipairs(GROUPS) do
        local gx, gy, scale = group[1], group[2], group[3]
        if blossom then gx, gy = gx * 1.18, gy * 0.76 - 12 end
        stretchX = 0.86 + (i * 3 % 5) * 0.09
        stretchY = 1.12 - (i * 2 % 5) * 0.07
        skew = (i % 3 - 1) * 0.16
        local outline = i % 2 == 0 and FLATTER or EDGE
        local sway = math.floor(wave(1, i * 0.035) * 1.3) / math.max(size, 0.1)
        gx = gx + sway
        local cx, cy = x + gx * size * mirror, base + gy * size
        local reach = scale * size * 25
        if cx + reach >= 0 and cx - reach <= w and cy + reach >= 0 and cy - reach <= h then
          shape(ink, 0.55, outline, gx, gy + 2, scale)
          shape(shadow, 1, outline, gx, gy, scale)
          shape(leaf, 0.9, LIT, gx, gy, scale)
          if alpha > 0.5 then
            shape(light, blossom and 0.35 or 0.3, TOP, gx, gy - 1, scale)
            shape(leaf, 0.85, {-9,5,-5,4,-3,6,0,4,3,6,0,8,-4,7,-7,9}, gx, gy, scale)
            shape(shadow, 0.72, {4,-1,8,-2,11,0,8,2,7,5,5,3}, gx, gy, scale)
            for j, mark in ipairs(MARKS) do
              local mx = gx + (mark[1] + (i + j) % 3 - 1) * scale
              local my = gy + mark[2] * scale
              local ms = mark[3] * scale
              if blossom then
                shape(light, j < 4 and 0.82 or 0.58,
                  {-3,0,-1,-2,1,-1,3,-2,5,0,4,2,1,2,0,4,-2,2,-4,2}, mx, my, ms)
                shape(shadow, 0.5, {1,1,3,0,3,2,1,3}, mx, my, ms)
              else
                shape(j < 4 and light or leaf, j < 4 and 0.6 or 0.95,
                  {-5,0,-3,-2,1,-2,2,-3,5,-2,3,0,0,0,-1,2,-4,2}, mx, my, ms)
                shape(shadow, 0.75, {-4,2,-1,0,2,1,4,0,3,2,0,3,-2,3}, mx, my, ms)
              end
            end
          end
        end
      end
    end

    return broadleaf
  end
end
