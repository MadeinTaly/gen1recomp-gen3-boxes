-- The marks: their window and what a cell shows
return function(mod, lib)
  local Font = require("src.render.Font")
  local Strings = require("src.core.Strings")
  -- The cursor is a glyph code, not a character: ">" is not in the charmap.
  local okTheme, Theme = pcall(require, "src.ui.Theme")
  if not okTheme then Theme = nil end
  local poly = lib("gen12/brushes").poly
  local layout = lib("gen12/layout").layout
  local marks = lib("gen12/marks")
  local MARK_ORDER, anyMarks = marks.MARK_ORDER, marks.anyMarks
  local getMark, setMark = marks.getMark, marks.setMark

  return function(game, self, parts)
    local fitTo, index, list = parts.fitTo, parts.index, parts.list
    local outline = parts.outline

    -- Tile-aligned in BIG, so its palette zone lands on the pixels it draws.
    local function markWindowRect()
      local L = layout(game)
      local k = L.cell / 28
      return 8 * k, 48 * k, 144 * k, 48 * k
    end

    local function openMarkWindowOnCursor()
      local mon = list()[index()]
      if not mon then return end
      self.markWindow = { mon = mon, cursor = 1 }
    end

    -- The list is vertical; left and right are kept for old habits.
    local function updateMarkWindow()
      local input = game.input
      local win = self.markWindow
      if input:wasPressed("left") or input:wasPressed("up") then
        win.cursor = win.cursor > 1 and win.cursor - 1 or #MARK_ORDER
      elseif input:wasPressed("right") or input:wasPressed("down") then
        win.cursor = win.cursor < #MARK_ORDER and win.cursor + 1 or 1
      elseif input:wasPressed("a") then
        local name = MARK_ORDER[win.cursor]
        setMark(win.mon, name, not getMark(win.mon, name))
      elseif input:wasPressed("b") then
        self.markWindow = nil
      end
    end

    -- Vector shapes on a white pad: the font has no glyph for them.
    local function drawShape(name, cx, cy, size)
      if name == "CIRCLE" then
        love.graphics.circle("fill", cx, cy, size / 2)
      elseif name == "SQUARE" then
        love.graphics.rectangle("fill", cx - size / 2, cy - size / 2, size, size)
      elseif name == "TRIANGLE" then
        poly("fill", cx, cy - size / 2,
          cx - size / 2, cy + size / 2, cx + size / 2, cy + size / 2)
      elseif name == "HEART" then
        local r = size / 4
        love.graphics.circle("fill", cx - r, cy - r, r)
        love.graphics.circle("fill", cx + r, cy - r, r)
        poly("fill", cx - size / 2, cy - r,
          cx + size / 2, cy - r, cx, cy + size / 2)
      end
    end

    local function drawMarks(mon, x, y)
      if not anyMarks(mon) then return end
      local cell = layout(game).cell
      local k = cell / 28
      local size = 4 * k
      local gap = k
      local totalW = #MARK_ORDER * size + (#MARK_ORDER - 1) * gap
      local px = x + gap
      local py = y + cell - size - gap
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", px - gap, py - gap,
        totalW + 2 * gap, size + 2 * gap)
      love.graphics.setColor(0, 0, 0, 1)
      for i, name in ipairs(MARK_ORDER) do
        if getMark(mon, name) then
          local cx = px + (i - 1) * (size + gap) + size / 2
          drawShape(name, cx, py + size / 2, size)
        end
      end
    end

    -- Drawn by the box screen, not a ChoiceBox: that is not opaque, and under
    -- BIG it would drop the canvas to 160x144 with this screen still drawing.
    local function drawMarkWindow()
      local win = self.markWindow
      if not win then return end
      local x, y, w, h = markWindowRect()
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", x, y, w, h)
      love.graphics.setColor(0, 0, 0, 1)
      outline(x, y, w, h)
      -- the game's own arrow, or an outline on a boot without Theme
      local rowY = y + 4
      for i, name in ipairs(MARK_ORDER) do
        local text = fitTo((getMark(win.mon, name) and "*" or " ") .. Strings(name),
          w - 24)
        Font.draw(text, x + 16, rowY)
        if i == win.cursor then
          if Theme and Theme.cursor then
            Font.drawCode(Theme.cursor, x + 6, rowY)
          else
            outline(x + 4, rowY - 1, Font.width(text) + 14, 10)
          end
        end
        rowY = rowY + 10
      end
    end

    parts.markWindowRect = markWindowRect
    parts.openMarkWindowOnCursor = openMarkWindowOnCursor
    parts.updateMarkWindow = updateMarkWindow
    parts.drawMarks = drawMarks
    parts.drawMarkWindow = drawMarkWindow
  end
end
