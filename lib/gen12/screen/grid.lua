-- The cursor, the panels and the cells, for keys and fingers
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Party = require("src.pokemon.Party")
  local wrapOn = lib("gen12/settings").wrapOn
  local layoutLib = lib("gen12/layout")
  local COLS, ROWS = layoutLib.COLS, layoutLib.ROWS
  local PARTY_COLS, PARTY_ROWS = layoutLib.PARTY_COLS, layoutLib.PARTY_ROWS
  local layout = layoutLib.layout
  local boxList = lib("gen12/storage").boxList

  return function(game, self, parts)
    -- Panels fill across first, then down. `self.panel` is the one the cursor is
    -- in and save.currentBox follows it, so every action works on that box. Only
    -- a full-screen layout has panels.
    local function panelsShown(L)
      return L.acrossN * L.downN
    end

    local function panelOrigin(L, p)
      local c, r = p % L.acrossN, math.floor(p / L.acrossN)
      return L.gridX + c * L.panelW, L.gridY + r * L.panelH
    end

    -- which box a panel is showing: the page starts at pageBox and runs on
    local function panelBox(p)
      return ((self.pageBox or 1) - 1 + p) % Boxes.COUNT + 1
    end

    local function cols() return self.mode == "box" and COLS or PARTY_COLS end
    local function rows() return self.mode == "box" and ROWS or PARTY_ROWS end
    local function list()
      return self.mode == "box" and boxList(game) or game.save.party
    end
    local function capacity()
      return self.mode == "box" and Boxes.CAPACITY or Party.MAX
    end

    local function index() return self.row * cols() + self.col + 1 end

    -- Makes a box visible and puts the cursor in it. In FULL SCREEN the box may
    -- not be on the page, and setting currentBox alone would leave the cursor
    -- on another box.
    local function focusBox(boxNum)
      game.save.currentBox = boxNum
      local L = layout(game)
      if not L.full then return end
      local shown = panelsShown(L)
      -- already on the page: keep it; otherwise it becomes the first panel
      local page = self.pageBox or 1
      local at = (boxNum - page) % Boxes.COUNT
      if at >= shown then
        self.pageBox = boxNum
        at = 0
      end
      self.panel = at
    end

    self.focusBox = focusBox
    self.panelBox = panelBox

    local function changeBox(step)
      if self.mode ~= "box" then return end
      local n = Boxes.COUNT
      focusBox(((game.save.currentBox - 1 + step) % n) + 1)
    end

    -- Turns the page of boxes by `by`, around the ends.
    local function scrollPage(by)
      self.pageBox = ((self.pageBox or 1) - 1 + by) % Boxes.COUNT + 1
    end

    -- Walking off a panel steps to the next one, and off the last one scrolls
    -- the page of boxes: by one across, by a row of panels down.
    local function movePanel(dc, dr)
      local L = layout(game)
      local across, down = L.acrossN, L.downN
      local p = self.panel or 0
      local pc, pr = p % across + dc, math.floor(p / across) + dr
      if pc < 0 or pc >= across then scrollPage(dc) end
      if pr < 0 or pr >= down then scrollPage(dr * across) end
      pc = math.max(0, math.min(across - 1, pc))
      pr = math.max(0, math.min(down - 1, pr))
      self.panel = pr * across + pc
      game.save.currentBox = panelBox(self.panel)
    end

    -- One step inside a full-screen panel, or off it.
    local function moveInPanels(dc, dr, c, r)
      if c < 0 or c >= cols() then
        movePanel(dc, 0)
        self.col = c < 0 and (cols() - 1) or 0
      elseif r < 0 then
        -- up out of the top row is this panel's own name, not the panel above
        self.header = true
      elseif r >= rows() then
        movePanel(0, dr)
        self.row = 0
      else
        self.col, self.row = c, r
      end
    end

    local function move(dc, dr)
      local c, r = self.col + dc, self.row + dr
      if self.mode == "box" then
        if layout(game).full then return moveInPanels(dc, dr, c, r) end
        if c < 0 or c >= cols() then
          changeBox(dc)
          self.col = c < 0 and (cols() - 1) or 0
          return
        end
      end
      if wrapOn() then
        c, r = c % cols(), r % rows()
      else
        c = math.max(0, math.min(cols() - 1, c))
        r = math.max(0, math.min(rows() - 1, r))
      end
      self.col, self.row = c, r
    end

    local function switchMode()
      self.mode = self.mode == "box" and "party" or "box"
      self.col, self.row = 0, 0
      -- the party pane has no header
      self.header = false
    end

    -- A drag changes box where one box fills the grid. In FULL SCREEN it scrolls
    -- pageBox by a row of panels, on the axis that has more than one panel.
    self.touchScroll = function(dir, axis)
      -- a popup owns the finger as it owns the keys
      if self.news or self.paperPick or self.markWindow or parts.comparing() then
        local btn
        if self.news or axis == "x" then btn = dir > 0 and "right" or "left"
        else btn = dir > 0 and "down" or "up" end
        pcall(function() mod.input:tap(game, btn) end)
        return true
      end
      if self.mode ~= "box" then return false end
      local L = layout(game)
      if not L.full then
        local was = game.save.currentBox
        changeBox(dir)
        return game.save.currentBox ~= was
      end
      local across, down = L.acrossN, L.downN
      local wants = (down > 1 and "y") or (across > 1 and "x") or "y"
      if axis ~= wants then return false end
      local was = self.pageBox or 1
      scrollPage(dir * (wants == "y" and across or 1))
      game.save.currentBox = panelBox(self.panel or 0)
      return self.pageBox ~= was
    end

    local function cellRect(i0, mode, panel)
      local L = layout(game)
      mode = mode or self.mode
      local n = mode == "box" and COLS or PARTY_COLS
      local c, r = i0 % n, math.floor(i0 / n)
      if mode ~= "box" then
        return L.partyX + c * L.cell, L.partyY + r * L.cell
      end
      if L.full then
        local ox, oy = panelOrigin(L, panel or self.panel or 0)
        return ox + c * L.cell, oy + 14 + r * L.cell
      end
      return L.gridX + c * L.cell, L.gridY + r * L.cell
    end
    self.cellRect = cellRect

    -- cellRect read backwards. Full screen answers the panel too, because there
    -- the same cell index exists once per box.
    local function hitAt(px, py)
      local L = layout(game)
      if not L or not L.cell or L.cell <= 0 then return nil end
      if self.mode == "box" and L.full then
        for p = 0, panelsShown(L) - 1 do
          local ox, oy = panelOrigin(L, p)
          local c = math.floor((px - ox) / L.cell)
          local r = math.floor((py - (oy + 14)) / L.cell)
          if c >= 0 and r >= 0 and c < COLS and r < ROWS then
            return r * COLS + c, p
          end
        end
        return nil
      end
      local bx = self.mode == "box" and L.gridX or L.partyX
      local by = self.mode == "box" and L.gridY or L.partyY
      local c = math.floor((px - bx) / L.cell)
      local r = math.floor((py - by) / L.cell)
      if c < 0 or r < 0 or c >= cols() or r >= rows() then return nil end
      return r * cols() + c, nil
    end
    self.hitAt = hitAt

    -- Both answer true when they did something, so the hook knows whether to
    -- consume the event.
    self.touchTap = function(i0, panel)
      if self.news or self.paperPick or self.markWindow or parts.comparing() then return false end
      local c, r = i0 % cols(), math.floor(i0 / cols())
      local otherPanel = panel ~= nil and panel ~= (self.panel or 0)
      if otherPanel or c ~= self.col or r ~= self.row then
        if otherPanel then
          self.panel = panel
          if layout(game).full then game.save.currentBox = panelBox(panel) end
        end
        self.col, self.row = c, r
        self.header = false
        return true
      end
      -- A second tap on the cell under the cursor is A, queued as a real press
      -- because what A does depends on the mode.
      pcall(function() mod.input:tap(game, "a") end)
      return true
    end

    parts.list = list
    parts.capacity = capacity
    parts.index = index
    parts.focusBox = focusBox
    parts.panelsShown = panelsShown
    parts.panelBox = panelBox
    parts.cols = cols
    parts.cellRect = cellRect
    parts.rows = rows
    parts.changeBox = changeBox
    parts.movePanel = movePanel
    parts.move = move
    parts.switchMode = switchMode
    parts.panelOrigin = panelOrigin
  end
end
