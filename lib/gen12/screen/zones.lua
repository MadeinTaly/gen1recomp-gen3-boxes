-- Which palette colours what
return function(mod, lib)
  local isGen2 = lib("gen12/settings").isGen2
  local layout = lib("gen12/layout").layout
  local paperOf = lib("gen12/papers").paperOf

  -- every zone is a scissored blit of the whole canvas
  local MAX_ZONES = 40

  return function(game, self, parts)
    local cellRect, cols, list = parts.cellRect, parts.cols, parts.list
    local markWindowRect, panelBox = parts.markWindowRect, parts.panelBox
    local panelsShown = parts.panelsShown

    -- zones are addressed in tiles
    local function onTiles(L)
      return L.cell % 8 == 0 and L.gridX % 8 == 0 and L.gridY % 8 == 0
        and L.partyX % 8 == 0 and L.partyY % 8 == 0
    end

    -- The wallpaper under the cursor's pane: the chooser's pick while it is
    -- open, none for a party pane outside full screen.
    local function currentPaper(L)
      local pick = self.paperPick
      if self.mode == "box" and pick then return paperOf(pick.box, pick) end
      if self.mode == "box" or L.full then return paperOf(game.save.currentBox) end
      return nil
    end

    -- True when nothing will colour the cells by zone, so the picture has to
    -- carry its own colours: always on Gold, which has no palette pass, and on
    -- Gen 1 whenever sgbPalettes opts the surface out of the remap.
    local function remapOff()
      if isGen2(game) then return true end
      local L = layout(game)
      if not onTiles(L) then return false end
      local paper = currentPaper(L)
      if not (paper and paper.palette) then return false end
      local okFX, FX = pcall(require, "src.render.PaletteFX")
      return okFX and type(FX.trueColorZone) == "function" or false
    end
    self.remapOff = remapOff

    -- ------- a palette per Pokemon
    --
    -- Gen 1 only. One zone per occupied cell, each the species' own palette; a
    -- 28-pixel cell is not whole tiles and gets none. Never called on Gold.
    function self:sgbPalettes()
      local L = layout(game)
      -- A stray offset would slide every palette off its sprite.
      if not onTiles(L) then return nil end
      local PaletteFX = require("src.render.PaletteFX")
      local tiles = L.cell / 8

      -- The base zone comes first and covers the whole surface: what no zone
      -- covers composites black. PaletteFX.whole() is fixed at 160x144.
      local paper = currentPaper(L)

      -- A wallpaper is already coloured, and remapping it would flatten it onto
      -- four tones, so a surface with painted art anywhere on it opts out. In full
      -- screen that means any panel, not only the cursor's.
      local painted = paper and paper.palette
      if not painted and L.full and self.mode == "box" then
        for p = 0, panelsShown(L) - 1 do
          local pp = paperOf(panelBox(p))
          if pp and pp.palette then painted = pp.palette; break end
        end
      end
      local bare = painted
        and type(PaletteFX.trueColorZone) == "function"
        and PaletteFX.trueColorZone(0, 0, L.w / 8 - 1, L.h / 8 - 1)
      local zones = {
        bare or PaletteFX.zone((paper and paper.palette) or PaletteFX.GRAYS,
          0, 0, L.w / 8 - 1, L.h / 8 - 1),
      }

      local function addZone(mon, x, y)
        local colors = PaletteFX.monPal(game.data, mon.species)
        if not colors then return end
        local tx, ty = x / 8, y / 8
        zones[#zones + 1] = PaletteFX.zone(colors, tx, ty, tx + tiles - 1, ty + tiles - 1)
      end
      local function addCells(set, panel)
        for i, mon in ipairs(set) do
          if #zones >= MAX_ZONES then break end
          addZone(mon, cellRect(i - 1, nil, panel))
        end
      end

      -- On a scene there are no per-cell zones: a zone is a rectangle and would
      -- repaint the wallpaper around the sprite. paintPic colours the picture.
      if not bare then
        -- only the pane on screen: the two overlap
        if L.full and self.mode == "box" then
          for p = 0, panelsShown(L) - 1 do
            addCells(game.save.boxes[panelBox(p)] or {}, p)
          end
        else
          addCells(list())
        end
        -- the carried mon needs a zone of its own
        if self.held then addZone(self.held.mon, cellRect(self.row * cols() + self.col)) end
      end
      -- last, so it draws in clean greys over any species' zone
      if self.markWindow then
        local x, y, w, h = markWindowRect()
        zones[#zones + 1] =
          PaletteFX.zone(PaletteFX.GRAYS, x / 8, y / 8, (x + w) / 8 - 1, (y + h) / 8 - 1)
      end

      return zones
    end

    parts.remapOff = remapOff
  end
end
