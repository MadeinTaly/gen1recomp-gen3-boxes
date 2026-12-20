-- CIRCUIT
return function(mod, lib)
  return function(b)
    local w, h, phase = b.w, b.h, b.phase
    local rect, stroke, wave = b.rect, b.stroke, b.wave

    for y = 0, h, 4 do rect(2, 0.24, 0, y, w, 1) end
    -- Each charge follows the exact copper path, including both bends.
    for row = 0, math.ceil(h / 40) do
      for col = 0, math.ceil(w / 64) do
        local x, y = col * 64 - 12, row * 40 + 10
        local bend = 12 + (row + col) % 3 * 6
        local turn = (row + col) % 2 == 0 and 10 or -10
        stroke(3, 0.46, x, y, x + bend, y, 1)
        stroke(3, 0.46, x + bend, y, x + bend, y + turn, 1)
        stroke(3, 0.46, x + bend, y + turn, x + 51, y + turn, 1)
        stroke(2, 0.9, x, y + 3, x + bend - 3, y + 3, 1)
        for _, pad in ipairs({{x, y}, {x + 51, y + turn}}) do
          rect(3, 0.7, pad[1] - 2, pad[2] - 2, 5, 5)
          rect(1, 1, pad[1] - 1, pad[2] - 1, 3, 3)
        end
        local length = 51 + math.abs(turn)
        local position = (phase * 4 + (row * 3 + col) * 0.13) % 1 * length
        local fade = math.min(1, position / 8, (length - position) / 8)
        for tail = 0, 4 do
          local d = position - tail * 2
          if d >= 0 then
            local px, py
            if d <= bend then px, py = x + d, y
            elseif d <= bend + math.abs(turn) then px, py = x + bend, y + (d - bend) * (turn > 0 and 1 or -1)
            else px, py = x + d - math.abs(turn), y + turn end
            rect(4, (0.9 - tail * 0.17) * fade, px, py, 1, 1)
          end
        end
      end
    end
    for row = 0, math.ceil(h / 80) do
      for col = 0, math.ceil(w / 96) do
        local x, y = col * 96 + 34, row * 80 + 43
        for pin = 0, 3 do
          rect(3, 0.8, x - 3, y + 2 + pin * 4, 3, 2)
          rect(3, 0.8, x + 20, y + 2 + pin * 4, 3, 2)
        end
        rect(3, 0.65, x, y, 20, 18)
        rect(1, 1, x + 1, y + 1, 18, 16)
        rect(2, 1, x + 3, y + 3, 14, 12)
        rect(3, 0.45, x + 6, y + 7, 8, 1)
        rect(3, 0.4, x + 6, y + 10, 5, 1)
        rect(4, 0.35 + 0.3 * wave(2, row / 5 + col / 7), x + 3, y + 3, 2, 2)
      end
    end
    for i = 0, math.ceil(w / 37) do
      local x, y = i * 37 + 5, h - 8
      rect(3, 0.45, x, y, 8, 4)
      rect(1, 1, x + 2, y + 1, 4, 2)
    end
  end
end
