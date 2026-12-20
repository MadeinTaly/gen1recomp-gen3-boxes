-- The size of the surface and where the grid sits on it
return function(mod, lib)
  local settings = lib("gen12/settings")
  local fullOn, gridChoice = settings.fullOn, settings.gridChoice
  local isGen2 = settings.isGen2

  local COLS, ROWS = 5, 4
  local PARTY_COLS, PARTY_ROWS = 3, 2

  -- A 56-pixel cell is seven tiles, so it can carry a palette zone; a 28-pixel
  -- one is three and a half and cannot. BIG asks for its surface via uiSize().
  local LAYOUT = {
    classic = { cell = 28, gridX = 10, gridY = 16, partyX = 38, partyY = 40,
                scale = 0.5, w = 160, h = 144 },
    -- 16, not 20: the grid origin has to fall on a whole tile.
    big     = { cell = 56, gridX = 16, gridY = 32, partyX = 72, partyY = 72,
                scale = 1, w = 320, h = 288 },
  }

  -- ------- FULL SCREEN: a surface shaped like the device
  --
  -- The engine takes any surface between 160x144 and 640x576 through uiSize()
  -- and falls back to 160x144 outside it (Renderer:setUISize).
  local MIN_W, MIN_H, MAX_W, MAX_H = 160, 144, 640, 576

  -- 56 is the size of a battle picture, so it is drawn whole.
  local FULL_CELL = 56

  local function fullCell()
    return gridChoice() == "classic" and 28 or FULL_CELL
  end

  -- a 5x4 box, plus its own name row
  local function panelSize(cell)
    return 5 * cell + 8, 4 * cell + 24
  end

  local function windowSize()
    local ok, w, h = pcall(function()
      return love.graphics.getDimensions()
    end)
    if ok and type(w) == "number" and w > 0 and h > 0 then return w, h end
    return MIN_W, MIN_H
  end

  local function fullLayout()
    local ww, wh = windowSize()
    -- The window's own proportions, as large as the engine's caps allow. The
    -- scale is fractional; wantsFillScale tells the renderer to blit at it.
    local cell = fullCell()
    local panelW, panelH = panelSize(cell)
    local k = math.max(ww / MAX_W, wh / MAX_H, 1)
    local w = math.max(MIN_W, math.min(MAX_W, math.floor(ww / k)))
    local h = math.max(MIN_H, math.min(MAX_H, math.floor(wh / k)))
    -- One whole panel has to fit across, even on a narrow phone.
    w = math.max(w, math.min(MAX_W, panelW + 8))
    w, h = w - w % 8, h - h % 8
    -- whole tiles: palette zones are addressed in tiles
    local acrossN = math.max(1, math.floor((w - 8) / panelW))
    local downN = math.max(1, math.floor((h - 20) / panelH))
    return {
      cell = cell, scale = 1, w = w, h = h,
      full = true, acrossN = acrossN, downN = downN,
      panelW = panelW, panelH = panelH,
      -- Every origin is a multiple of 8: zones are addressed in tiles, and the
      -- palette pass emits none at all when an origin is off the tile grid.
      gridX = math.floor(((w - acrossN * panelW) / 2 + 6) / 8) * 8,
      gridY = 24,
      partyX = math.floor((w - PARTY_COLS * cell) / 16) * 8,
      partyY = math.floor((h - PARTY_ROWS * cell) / 16) * 8,
    }
  end

  local function layout(game)
    -- Gen 1 asks for the full surface through uiSize(), Gold draws itself over
    -- the window through drawWidescreen. BIG is Gen 1 only: Game2 never asks a
    -- state for its uiSize.
    if fullOn() then return fullLayout() end
    if isGen2(game) then return LAYOUT.classic end
    return LAYOUT[gridChoice()] or LAYOUT.classic
  end

  return {
    layout = layout,
    COLS = COLS,
    ROWS = ROWS,
    PARTY_COLS = PARTY_COLS,
    PARTY_ROWS = PARTY_ROWS,
    LAYOUT = LAYOUT,
  }
end
