-- The frame: wallpaper, bands, panels, cells, cursor and footer
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Font = require("src.render.Font")
  local Party = require("src.pokemon.Party")
  local Strings = require("src.core.Strings")
  local grid = lib("gen12/layout")
  local COLS, ROWS, layout = grid.COLS, grid.ROWS, grid.layout
  local painter = lib("gen12/painter")
  local bandTint, captionInk = painter.bandTint, painter.captionInk
  local drawWallpaper, reshade = painter.drawWallpaper, painter.reshade
  local papers = lib("gen12/papers")
  local artOf, paperOf = papers.artOf, papers.paperOf
  local settings = lib("gen12/settings")
  local storage = lib("gen12/storage")
  local boxName, nameOf = storage.boxName, storage.nameOf

  local WHITE = { 255, 255, 255 }
  local NOTICE_SECONDS = 1.5

  return function(game, self, parts)
    local CAPTION_BAND, TEXT_X = parts.CAPTION_BAND, parts.TEXT_X
    local caption, fit, fitTo = parts.caption, parts.fit, parts.fitTo
    local footerY, outline = parts.footerY, parts.outline
    local cellRect, cols, rows = parts.cellRect, parts.cols, parts.rows
    local index, list = parts.index, parts.list
    local panelBox, panelOrigin = parts.panelBox, parts.panelOrigin
    local panelsShown = parts.panelsShown
    local drawMarks, drawMarkWindow = parts.drawMarks, parts.drawMarkWindow
    local drawPic = parts.drawPic

    -- the suite and the offline renderers draw through these
    self.drawArt = painter.drawArt
    self.drawWallpaper = function(paper, w, h, style)
      return drawWallpaper(paper, w, h, style, self.paperTick)
    end

    -- Paints with the origin at (x, y); a painter that fails leaves no
    -- transform behind.
    local function paintAt(x, y, paint)
      local ok = pcall(function()
        love.graphics.push()
        love.graphics.translate(x, y)
        paint()
        love.graphics.pop()
      end)
      if not ok then pcall(love.graphics.pop) end
    end

    -- A pale square over the scene, so a Pokemon sits on something light.
    local function drawCellWash(x, y, size)
      local alpha = settings.slotAlpha()
      if alpha <= 0 then return end
      love.graphics.setColor(1, 1, 1, alpha)
      love.graphics.rectangle("fill", x, y, size, size)
      love.graphics.setColor(0, 0, 0, 1)
    end

    local function drawSlot(mon, x, y, size)
      drawCellWash(x, y, size)
      love.graphics.setColor(0, 0, 0, 0.25)
      outline(x, y, size, size)
      love.graphics.setColor(1, 1, 1, 1)
      if mon then drawPic(mon, x, y) end
      love.graphics.setColor(0, 0, 0, 1)
    end

    -- BANDS: the header and the footer, and the ink their captions need. They
    -- follow the palette the style draws with, not the scene's own.
    local function drawBands(L, paper, style, headerH)
      local shown = reshade(paper, style)
      local band = settings.bandAlpha()
      parts.setInk(captionInk(shown))
      if band ~= 0 then
        local tint = bandTint(shown) or WHITE
        love.graphics.setColor(tint[1] / 255, tint[2] / 255, tint[3] / 255, band or 1)
        if headerH then love.graphics.rectangle("fill", 0, 0, L.w, headerH) end
        love.graphics.rectangle("fill", 0, footerY() - 2, L.w, L.h - footerY() + 2)
      end
      love.graphics.setColor(0, 0, 0, 1)
    end

    -- "HELLO 3/20", cut to what a panel has room for
    local function panelTitle(L, boxNum, mons)
      return fitTo(Strings("%s %d/%d", boxName(boxNum), #mons, Boxes.CAPACITY), L.panelW - 8)
    end

    -- PEEK in full screen: the next box in the strip left under the last panel
    local function drawNextPanel(L)
      local shown = panelsShown(L)
      local _, lastY = panelOrigin(L, shown - 1)
      local top = lastY + L.panelH
      local room = L.h - top - 12
      if room < 20 then return end
      local nextBox = panelBox(shown)
      paintAt(L.gridX - 4, top, function()
        drawWallpaper(paperOf(nextBox), L.panelW - 4, room, artOf(nextBox), self.paperTick)
      end)
      local mons = game.save.boxes[nextBox] or {}
      caption(panelTitle(L, nextBox, mons), L.gridX, top)
      local y = top + 14
      if y + 8 >= L.h - 12 then return end
      for c = 0, COLS - 1 do drawSlot(mons[c + 1], L.gridX + c * L.cell, y, L.cell) end
    end

    -- One scene per panel, the chooser's preview on the cursor's one. The
    -- surround stays white: a wallpaper belongs to one box.
    local function drawPanelScenes(L, paper, style)
      local w, h = L.panelW - 4, L.panelH - 4
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", 0, 0, L.w, L.h)
      for p = 0, panelsShown(L) - 1 do
        local ox, oy = panelOrigin(L, p)
        local pPaper, pStyle = paper, style
        if not (self.paperPick and p == (self.panel or 0)) then
          local boxNum = panelBox(p)
          pPaper, pStyle = paperOf(boxNum), artOf(boxNum)
        end
        paintAt(ox - 4, oy, function()
          -- drawWallpaper paints nothing on PLAIN, so white goes first
          love.graphics.setColor(1, 1, 1, 1)
          love.graphics.rectangle("fill", 0, 0, w, h)
          love.graphics.setColor(0, 0, 0, 1)
          drawWallpaper(pPaper, w, h, pStyle, self.paperTick)
        end)
      end
      if settings.peekOn() then drawNextPanel(L) end
    end

    -- PEEK: each neighbour's wallpaper and one column of its slots, in the
    -- margin the grid leaves
    local function drawNeighbours(L)
      local margin = L.gridX
      if margin < 10 then return end
      for side = -1, 1, 2 do
        local n = ((game.save.currentBox - 1 + side) % Boxes.COUNT) + 1
        local ox = side < 0 and (margin - L.cell) or (L.w - margin)
        paintAt(ox, 0, function()
          drawWallpaper(paperOf(n), L.cell, L.h, artOf(n), self.paperTick)
        end)
        local mons = game.save.boxes[n] or {}
        for r = 0, ROWS - 1 do
          drawSlot(mons[r * COLS + (side < 0 and COLS or 1)], ox, L.gridY + r * L.cell, L.cell)
        end
      end
    end

    local function drawBoxBackdrop(L)
      -- while the chooser is open the box wears what it points at
      local pick = self.paperPick
      local boxNum = pick and pick.box or game.save.currentBox
      local paper, style = paperOf(boxNum, pick), artOf(boxNum, pick)
      if L.full then
        drawPanelScenes(L, paper, style)
      else
        drawWallpaper(paper, L.w, L.h, style, self.paperTick)
        if settings.peekOn() and not pick then drawNeighbours(L) end
      end
      -- the height of the caption, not of the margin above the grid
      drawBands(L, paper, style, not L.full and math.min(L.gridY - 2, CAPTION_BAND) or nil)
    end

    local function drawPartyBackdrop(L)
      -- in full screen the party pane wears the scene of the cursor's box
      if not L.full then
        -- a white page: no ink left over from the box's scene
        parts.setInk(nil)
        return
      end
      local paper, style = paperOf(game.save.currentBox), artOf(game.save.currentBox)
      drawWallpaper(paper, L.w, L.h, style, self.paperTick)
      drawBands(L, paper, style, CAPTION_BAND)
    end

    -- Which box, how full, and the MENU button. The cursor on this row is an
    -- outline to the button's far edge.
    local function drawHeader(L, onHeader)
      local set = list()
      local title, button
      if self.mode == "box" then
        title = Strings("BOX %d %d/%d", game.save.currentBox, #set, Boxes.CAPACITY)
        button = Strings("MENU")
      else
        title = Strings("PARTY %d/%d", #set, Party.MAX)
      end
      local buttonW = button and Font.width(button) or 0
      local buttonX = L.w - TEXT_X - buttonW
      -- the title yields to the button
      local shown = button and fitTo(title, buttonX - TEXT_X - 6) or fit(title)
      caption(shown, TEXT_X, 2)
      if button then
        caption(button, buttonX, 2)
        outline(buttonX - 3, 0, buttonW + 6, 11)
      end
      if onHeader then
        local right = button and (buttonX + buttonW + 3) or (TEXT_X + Font.width(shown) + 2)
        outline(TEXT_X - 2, 0, right - (TEXT_X - 2), 11)
      end
    end

    -- a ticked slot, in MOVE MANY: a filled corner
    local function drawTick(L, x, y)
      local size = math.max(4, math.floor(L.cell / 4))
      love.graphics.setColor(0, 0, 0, 0.75)
      love.graphics.rectangle("fill", x + 1, y + 1, size, size)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", x + 2, y + 2, size - 2, size - 2)
      love.graphics.setColor(0, 0, 0, 1)
    end

    local function drawCells(L, panel, mons)
      local ticks = self.moveMany and game.save.currentBox == self.manyBox
        and (panel == nil or panelBox(panel) == self.manyBox)
      for i0 = 0, cols() * rows() - 1 do
        local x, y = cellRect(i0, nil, panel)
        local mon = mons[i0 + 1]
        drawSlot(mon, x, y, L.cell)
        if mon then drawMarks(mon, x, y) end
        if ticks and self.many[i0 + 1] then drawTick(L, x, y) end
      end
    end

    local function drawPanels(L)
      for p = 0, panelsShown(L) - 1 do
        local boxNum = panelBox(p)
        local mons = game.save.boxes[boxNum] or {}
        local ox, oy = panelOrigin(L, p)
        local title = panelTitle(L, boxNum, mons)
        caption(title, ox, oy)
        if self.header and p == (self.panel or 0) then
          outline(ox - 2, oy - 2, Font.width(title) + 4, 12)
        end
        drawCells(L, p, mons)
      end
    end

    -- corner brackets around a cell, scaled with it
    local function drawBrackets(cell, cx, cy)
      local t = math.max(1, math.floor(cell / 14))
      local arm = math.floor(cell / 3)
      local x0, y0 = cx - t, cy - t
      local x1, y1 = cx + cell, cy + cell
      love.graphics.rectangle("fill", x0, y0, arm, t)
      love.graphics.rectangle("fill", x0, y0, t, arm)
      love.graphics.rectangle("fill", x1 - arm + t, y0, arm, t)
      love.graphics.rectangle("fill", x1, y0, t, arm)
      love.graphics.rectangle("fill", x0, y1, arm, t)
      love.graphics.rectangle("fill", x0, y1 - arm + t, t, arm)
      love.graphics.rectangle("fill", x1 - arm + t, y1, arm, t)
      love.graphics.rectangle("fill", x1, y1 - arm + t, t, arm)
    end

    local function freshNotice()
      if not self.notice then return nil end
      local now = love.timer and love.timer.getTime() or 0
      if now - self.noticeAt >= NOTICE_SECONDS then self.notice = nil end
      return self.notice
    end

    -- the notice if one is fresh, else what the cursor is on
    local function footerLine(L, onHeader)
      local notice = freshNotice()
      if notice then return notice end
      if self.markMode then return Strings("MARK MODE B:DONE") end
      -- on the header no cell is selected
      local mon = self.held and self.held.mon or (not onHeader and list()[index()])
      if mon then
        -- an egg shows no level (#8)
        if mon.isEgg then return nameOf(game, mon) end
        return Strings("%s :L%d", nameOf(game, mon), mon.level or 0)
      end
      if onHeader then return Strings("A:BOX MENU B:EXIT") end
      if self.mode ~= "box" then return Strings("SEL:BOX B:EXIT") end
      return L.full and Strings("UP:BOX NAME SEL:PARTY") or Strings("SEL:PARTY B:EXIT")
    end

    local function drawFooter(L, onHeader)
      local scene, artist = parts.chooserLine()
      if scene then
        caption(fit(scene), TEXT_X, footerY())
        caption(artist, L.w - TEXT_X - Font.width(artist), footerY())
      else
        caption(fit(footerLine(L, onHeader)), TEXT_X, footerY())
      end
    end

    function self:draw()
      love.graphics.clear(1, 1, 1, 1)
      love.graphics.setColor(0, 0, 0, 1)
      -- a full-screen frame's transform is not this one's
      if not self:drawsWidescreen() then self.touchXform = nil end
      -- once a frame, not once a cell
      self.remapNow = parts.remapOff()

      local L = layout(game)
      local inBox = self.mode == "box"
      local onHeader = inBox and self.header
      if inBox then drawBoxBackdrop(L) else drawPartyBackdrop(L) end
      if L.full and inBox then
        drawPanels(L)
      else
        drawHeader(L, onHeader)
        drawCells(L, nil, list())
      end

      -- the cursor goes over the art it points at
      local cx, cy = cellRect(self.row * cols() + self.col, nil, self.panel)
      if not onHeader then drawBrackets(L.cell, cx, cy) end
      -- the carried mon rides just above the cursor
      if self.held then
        love.graphics.setColor(1, 1, 1, 1)
        drawPic(self.held.mon, cx, cy - 10)
        love.graphics.setColor(0, 0, 0, 1)
      end

      drawFooter(L, onHeader)
      drawMarkWindow()
      if parts.comparing() then parts.drawCompare() end
      if self.news then parts.drawNews() end
    end
  end
end
