-- The keys, for the grid and for whatever is open over it
return function(mod, lib)
  local Strings = require("src.core.Strings")
  local wrapOn = lib("gen12/settings").wrapOn
  local layout = lib("gen12/layout").layout

  return function(game, self, parts)
    local back, changeBox = parts.back, parts.changeBox
    local findNext, grab, index = parts.findNext, parts.grab, parts.index
    local list, move, movePanel = parts.list, parts.move, parts.movePanel
    local moveTicked, openBoxMenu = parts.moveTicked, parts.openBoxMenu
    local openMarkWindowOnCursor = parts.openMarkWindowOnCursor
    local place, rows, say = parts.place, parts.rows, parts.say
    local showStats, switchMode = parts.showStats, parts.switchMode
    local updateChooser, updateMarkWindow = parts.updateChooser, parts.updateMarkWindow
    local updateNews = parts.updateNews

    local function updateHeader()
      local input = game.input
      local L = layout(game)
      if input:wasPressed("down") then
        self.header = false
      elseif input:wasPressed("left") then
        -- In full screen the name row steps between panels.
        if L.full then movePanel(-1, 0) else changeBox(-1) end
      elseif input:wasPressed("right") then
        if L.full then movePanel(1, 0) else changeBox(1) end
      elseif input:wasPressed("up") then
        if L.full then
          -- up from a name goes to the bottom row of the panel above
          movePanel(0, -1)
          self.header = false
          self.row = rows() - 1
        elseif wrapOn() then
          -- UP from the top row stopped here; UP again is what wraps.
          self.header = false
          self.row = rows() - 1
        end
      elseif input:wasPressed("a") then
        openBoxMenu()
      elseif input:wasPressed("start") then
        -- no summary to show here, so START is FIND NEXT
        if self.findQuery then findNext(self.findQuery) end
      elseif input:wasPressed("select") then
        switchMode()
      elseif input:wasPressed("b") then
        back()
      end
    end

    -- MOVE MANY: A ticks and unticks a slot.
    local function tick()
      local i = index()
      if game.save.currentBox ~= self.manyBox then
        say(Strings("TICKS BELONG TO BOX %d.", self.manyBox or 0))
      elseif not list()[i] then
        say(Strings("NOTHING THERE."))
      else
        self.many[i] = (not self.many[i]) or nil
        local n = 0
        for _ in pairs(self.many) do n = n + 1 end
        say(Strings("%d TICKED. START:MOVE", n))
      end
    end

    local function updateGrid()
      local input = game.input
      local ticking = self.moveMany and self.mode == "box"
      if input:wasPressed("up") then
        -- In full screen every panel's name leads to its own BOX MENU.
        if self.mode == "box" and self.row == 0 then
          self.header = true
        else
          move(0, -1)
        end
      elseif input:wasPressed("down") then move(0, 1)
      elseif input:wasPressed("left") then move(-1, 0)
      elseif input:wasPressed("right") then move(1, 0)
      elseif input:wasPressed("a") then
        if ticking then tick()
        elseif self.held then place()
        elseif self.compare then parts.pickCompared()
        elseif self.markMode then openMarkWindowOnCursor()
        else grab() end
      elseif input:wasPressed("select") then switchMode()
      elseif input:wasPressed("start") then
        if ticking then moveTicked() else showStats() end
      elseif input:wasPressed("b") then back() end
    end

    function self:update()
      -- The wallpaper clock: one tick per logic step, since draw can run more
      -- or less than once a frame. A popup owns the keys, but not the clock.
      self.paperTick = (self.paperTick or 0) + 1

      if self.news then updateNews()
      elseif self.paperPick then updateChooser()
      elseif self.markWindow then updateMarkWindow()
      elseif parts.comparing() then parts.updateCompare()
      elseif self.mode == "box" and self.header then updateHeader()
      else updateGrid() end
    end
  end
end
