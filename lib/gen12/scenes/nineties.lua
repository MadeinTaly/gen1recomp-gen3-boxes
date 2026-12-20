-- 90S: the MEMPHIS print and the PRISM one, from the same shapes
return function(mod, lib)
  local brushes = lib("gen12/brushes")

  -- Tones 5 to 7 are the print's own accents: paper, yellow and outline.
  local function printPaper(paper)
    local c = paper.palette
    local mono = true
    for i = 1, 4 do
      if math.max(c[i][1], c[i][2], c[i][3]) - math.min(c[i][1], c[i][2], c[i][3]) > 4 then mono = false end
    end
    return { palette = { c[1], c[2], c[3], c[4],
      mono and { 244, 244, 244 } or { 255, 248, 224 },
      mono and { 186, 186, 186 } or { 255, 216, 87 },
      mono and { 26, 26, 26 } or { 25, 21, 38 } } }
  end

  -- Adds the print's shapes to a set of brushes.
  local function withShapes(b)
    local w, h, stroke = b.w, b.h, b.stroke

    local function polygon(tone, alpha, ...)
      local points = { ... }
      for i = 1, #points do points[i] = math.floor(points[i]) end
      b.tone(tone, alpha)
      brushes.poly("fill", unpack(points))
    end
    local function point(x, y, angle, u, v)
      return math.floor(x + math.cos(angle) * u - math.sin(angle) * v),
        math.floor(y + math.sin(angle) * u + math.cos(angle) * v)
    end
    local function arc(x, y, radius, angle, sweep, tone, width)
      local reach = radius + width + 1
      if x + reach < 0 or x - reach > w or y + reach < 0 or y - reach > h then return end
      local count = math.ceil(radius * math.abs(sweep))
      for i = 0, count - 1 do
        local a, b = angle + sweep * i / count, angle + sweep * (i + 1) / count
        stroke(tone, 1, x + math.cos(a) * radius, y + math.sin(a) * radius,
          x + math.cos(b) * radius, y + math.sin(b) * radius, width)
      end
    end
    local function triangle(x, y, size, angle, tone, texture)
      local ax, ay = point(x, y, angle, -size * 0.55, -size * 0.45)
      local bx, by = point(x, y, angle, size * 0.65, -size * 0.15)
      local cx, cy = point(x, y, angle, -size * 0.15, size * 0.65)
      -- Include the offset shadow, outline and small printed curls in the bounds.
      if math.max(ax, bx, cx) < -6 or math.min(ax, bx, cx) > w + 6
        or math.max(ay, by, cy) < -6 or math.min(ay, by, cy) > h + 6 then return end
      polygon(7, 1, ax + 3, ay + 4, bx + 3, by + 4, cx + 3, cy + 4)
      polygon(tone, 1, ax, ay, bx, by, cx, cy)
      stroke(7, 1, ax, ay, bx, by, 1)
      stroke(7, 1, bx, by, cx, cy, 1)
      stroke(7, 1, cx, cy, ax, ay, 1)
      if texture then
        for u = 0.15, 0.8, 0.2 do
          for v = 0.15, 0.8 - u, 0.2 do
            local px, py = ax + (bx - ax) * u + (cx - ax) * v,
              ay + (by - ay) * u + (cy - ay) * v
            arc(px, py, 2, (u + v) * 14, math.pi, 7, 1)
          end
        end
      end
    end
    local function bar(x, y, length, angle, tone, stripes)
      local ax, ay = point(x, y, angle, -length / 2, -3)
      local bx, by = point(x, y, angle, length / 2, -3)
      local cx, cy = point(x, y, angle, length / 2, 3)
      local dx, dy = point(x, y, angle, -length / 2, 3)
      if math.max(ax, bx, cx, dx) < -6 or math.min(ax, bx, cx, dx) > w + 6
        or math.max(ay, by, cy, dy) < -6 or math.min(ay, by, cy, dy) > h + 6 then return end
      polygon(7, 1, ax + 3, ay + 3, bx + 3, by + 3, cx + 3, cy + 3, dx + 3, dy + 3)
      polygon(tone, 1, ax, ay, bx, by, cx, cy, dx, dy)
      stroke(7, 1, ax, ay, bx, by, 1)
      stroke(7, 1, dx, dy, cx, cy, 1)
      if stripes then
        for u = -length / 2 + 3, length / 2 - 3, 5 do
          local sx, sy = point(x, y, angle, u, -2)
          local ex, ey = point(x, y, angle, u - 2, 2)
          stroke(7, 1, sx, sy, ex, ey, 2)
        end
      end
    end
    local function zigzag(x, y, tone, size)
      if x + size * 5 + 5 < 0 or x > w or y + size + 5 < 0 or y > h then return end
      for i = 0, 4 do
        stroke(7, 1, x + i * size + 2, y + i % 2 * size + 2,
          x + (i + 1) * size + 2, y + (i + 1) % 2 * size + 2, 3)
      end
      for i = 0, 4 do
        stroke(tone, 1, x + i * size, y + i % 2 * size,
          x + (i + 1) * size, y + (i + 1) % 2 * size, 2)
      end
    end
    b.polygon, b.arc, b.triangle, b.bar, b.zigzag = polygon, arc, triangle, bar, zigzag
    return b
  end

  -- Calls draw(b, ox, oy, bob, drift, ...) for each repeat of an asymmetric
  -- print, not a lattice of identical cells.
  local function printer(draw)
    return function(base)
      local b = withShapes(brushes.new(printPaper(base.paper), base.w, base.h, base.t))
      for row = -1, math.ceil(b.h / 160) do
        for col = -1, math.ceil(b.w / 176) do
          local ox, oy = col * 176 + row % 2 * 88, row * 160
          local bob = math.floor(b.wave(1, col * 0.13 + row * 0.19) * 2)
          local drift = math.floor(b.wave(2, col * 0.21 + row * 0.11) * 2)
          draw(b, ox, oy, bob, drift)
        end
      end
    end
  end

  local function memphis(b, ox, oy, bob, drift)
    local arc, bar, triangle, zigzag = b.arc, b.bar, b.triangle, b.zigzag
    local ball, rect, wave = b.ball, b.rect, b.wave
    triangle(ox + 24 + bob, oy + 28, 39, -0.25, 5, true)
    triangle(ox + 141, oy + 5 + drift, 28, 0.68, 3, false)
    triangle(ox + 47, oy + 127 + bob, 28, -1.1, 3, false)
    arc(ox + 87, oy + 18, 14, -0.3 + wave(1) * 0.08, math.pi * 1.35, 7, 5)
    arc(ox + 87, oy + 18, 14, -0.3 + wave(1) * 0.08, math.pi * 1.35, 6, 3)
    arc(ox + 8, oy + 91, 13, 0.4, math.pi * 1.1, 7, 5)
    arc(ox + 8, oy + 91, 13, 0.4, math.pi * 1.1, 6, 3)
    bar(ox + 86 + drift, oy + 79, 30, -0.65, 2, false)
    bar(ox + 152, oy + 66 + bob, 32, 0.93, 5, true)
    triangle(ox + 120 + bob, oy + 129, 36, 1.48, 5, true)
    zigzag(ox + 111, oy + 43 + drift, 2, 4)
    for i = 0, 13 do
      local x = ox + 23 + i * 2
      local y = oy + 67 + math.floor(math.sin(i * 0.72) * 3)
      rect(7, 1, x, y, 2, 2)
    end
    arc(ox + 156, oy + 124, 9, -1.3, math.pi * 1.2, 7, 2)
    ball(7, 1, ox + 60, oy + 43, 2)
    ball(7, 1, ox + 107, oy + 98, 2)
    ball(7, 1, ox + 24, oy + 148, 2)
    rect(6, 1, ox + 69, oy + 105, 2, 4)
  end

  -- PRISM trades scattered motifs for angular folds and overlapping rings.
  local function prism(b, ox, oy, bob, drift)
    local arc, bar, triangle, zigzag = b.arc, b.bar, b.triangle, b.zigzag
    local ball, polygon, rect, stroke, tau = b.ball, b.polygon, b.rect, b.stroke, b.tau
    polygon(3, 0.18, ox - 10, oy + 14, ox + 63, oy - 14,
      ox + 75, oy + 10, ox + 2, oy + 38)
    polygon(2, 0.16, ox + 95, oy + 149, ox + 178, oy + 108,
      ox + 188, oy + 127, ox + 105, oy + 168)
    triangle(ox + 21, oy + 18 + bob, 48, 2.5, 3, false)
    triangle(ox + 25, oy + 28 + bob, 27, 2.5, 2, false)
    arc(ox + 128 + drift, oy + 26, 22, 0, tau, 7, 6)
    arc(ox + 128 + drift, oy + 26, 22, 0, tau, 6, 4)
    bar(ox + 130, oy + 42 + bob, 44, -0.55, 5, true)
    triangle(ox + 77 + bob, oy + 114, 49, -0.77, 2, false)
    triangle(ox + 72 + bob, oy + 102, 30, -0.77, 3, false)
    bar(ox + 24, oy + 89 + drift, 31, -1.08, 5, true)
    zigzag(ox + 119, oy + 102 + drift, 6, 5)
    arc(ox + 169, oy + 80, 16, 1.4, math.pi * 1.4, 7, 5)
    arc(ox + 169, oy + 80, 16, 1.4, math.pi * 1.4, 3, 3)
    for i = 0, 2 do
      stroke(5, 1, ox + 69 + i * 4, oy + 24, ox + 63 + i * 4, oy + 36, 1)
    end
    ball(5, 1, ox + 104, oy + 69, 2)
    ball(7, 1, ox + 47, oy + 66, 2)
    rect(2, 1, ox + 144, oy + 143, 3, 4)
    rect(6, 1, ox + 13, oy + 143, 4, 2)
  end

  return { memphis = printer(memphis), prism = printer(prism) }
end
