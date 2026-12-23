-- Where everything in ALL BOXES sits, in window units
return function(mod, lib)
  local pc = lib("gen3/state")
  local option = lib("gen3/options").option
  local session = lib("gen3/menu").session
  local ivevOn = lib("gen3/stat_table").on

  local StorageMod = require("src.core.game3.storage")
  local TILE_W, TILE_H, GAP = 160, 144, 8

  local function boxes()
    local storage = StorageMod.ensure(session())
    return storage and storage.boxes or {}, storage
  end

  local function windowSize()
    local ok, w, h = pcall(function() return require("src.render.GameViewport").dimensions() end)
    if ok and w and h then return w, h end
    return 1280, 960 -- headless: a desktop window's worth
  end

  -- the scale at which a grid of boxes fills a space
  local function gridScale(cols, rows, iw, ih)
    return math.min(iw / (cols * (TILE_W + GAP) - GAP), ih / (rows * (TILE_H + GAP) - GAP))
  end

  -- The grid that shows the most boxes, at most `cap`, at a readable scale;
  -- the biggest scale there is when none reaches that.
  local READABLE = 1.25
  local function bestGrid(iw, ih, total, cap)
    local best
    for cols = 1, 8 do
      for rows = 1, 8 do
        local sc = gridScale(cols, rows, iw, ih)
        local shown = math.min(cols * rows, total)
        if shown <= cap and (sc >= READABLE or not best) then
          if not best or (sc >= READABLE and (best.s < READABLE or shown > best.shown
              or (shown == best.shown and sc > best.s))) then
            best = { s = sc, cols = cols, rows = rows, shown = shown }
          end
        end
      end
    end
    return best
  end

  -- PAGE arrows at the ends and, between them, the cart's own PARTY POKeMON
  -- (96x16) and CLOSE BOX (72x16), as big as fits
  local function bottomButtons(w, h, k, kb, border)
    local size = 24 * kb
    local edge = border + 4 * k
    local y = h - border - size - 4 * k
    local room = w - 2 * (edge + size + 6 * k)
    local s = math.min(size / 16, (room - 6 * k) / 168)
    local partyW, closeW, bh = 96 * s, 72 * s, 16 * s
    local x = math.floor((w - (partyW + closeW + 6 * k)) / 2)
    local by = math.floor(y + (size - bh) / 2)
    return {
      { id = "prev", x = edge, y = y, w = size, h = size },
      { id = "party", x = x, y = by, w = partyW, h = bh, s = s },
      { id = "close", x = x + partyW + 6 * k, y = by, w = closeW, h = bh, s = s },
      { id = "next", x = w - edge - size, y = y, w = size, h = size },
    }
  end

  -- k: one frame pixel in window units; kb: one button pixel, at least 2 so a
  -- 24-pixel button is a comfortable finger.
  local function layout(w, h)
    local k = math.max(1, math.floor(math.min(w, h) / 360))
    local kb = math.max(2, k)
    local border, title, bar = 14 * k, 12 * kb, 24 * kb + 8 * k
    local ix, iw = border + 4 * k, w - 2 * border - 8 * k
    local top = border + title
    local total = math.max(1, #boxes())
    local best = bestGrid(iw, h - top - border - bar, total, math.huge)
    -- The card and the party row are at the boxes' scale, never under 2 so the
    -- 8-pixel font reads, never wider than the screen. Off, the boxes have
    -- their room.
    local bs = math.min(iw / 176, math.max(2, best.s))
    local card = option("gen3_card", true) ~= false
    -- SHOW IV/EV goes beside the card where the screen is wide enough, so the
    -- boxes lose nothing, and under it on a phone held upright.
    local stats = card and ivevOn() and (iw >= 240 * bs and "beside" or "under") or nil
    local cardW, cardU = stats == "beside" and 240 or 176, stats == "under" and 104 or 72
    local cardH = card and math.ceil(cardU * bs) or 0
    local partyOn = pc.view and pc.view.showParty
    local partyH = partyOn and math.ceil(32 * bs) or 0
    local iy = top + (card and cardH + 6 * k or 0) + (partyOn and partyH + 6 * k or 0)
    local ih = h - iy - border - bar
    best = bestGrid(iw, ih, total, math.huge)
    -- each zoom step halves how many boxes may show
    local zoom = pc.view and pc.view.zoom or 0
    if zoom > 0 then
      best = bestGrid(iw, ih, total, math.max(1, math.ceil(best.shown / 2 ^ zoom))) or best
    end
    local cols = math.min(best.cols, total)
    local rows = math.min(best.rows, math.ceil(total / cols))
    local sc = gridScale(cols, rows, iw, ih)
    local gw = (cols * (TILE_W + GAP) - GAP) * sc
    local gh = (rows * (TILE_H + GAP) - GAP) * sc
    local L = { s = sc, cols = cols, rows = rows, per = cols * rows, k = k, kb = kb,
                w = w, h = h, border = border,
                x = math.floor(ix + (iw - gw) / 2), y = math.floor(iy + (ih - gh) / 2) }
    -- the party row sits right on the grid's top, the card on the party row's
    local barX = math.floor((w - 176 * bs) / 2)
    local partyY = L.y - partyH - 4 * k
    if partyOn then L.party = { s = bs, x = barX, y = math.max(top, partyY) } end
    if card then
      local below = partyOn and partyY - 6 * k or L.y - 4 * k
      L.bar = { s = bs, x = math.floor((w - cardW * bs) / 2), y = math.max(top, below - cardH),
                w = cardW, h = cardU, stats = stats }
    end
    L.buttons = bottomButtons(w, h, k, kb, border)
    return L
  end

  local function tileAt(L, t)
    local col, row = t % L.cols, math.floor(t / L.cols)
    return L.x + col * (TILE_W + GAP) * L.s, L.y + row * (TILE_H + GAP) * L.s
  end
  local function tileOrigin(L, b) return tileAt(L, (b - 1) % L.per) end

  -- inside a tile, in its own 160x144 units: the cart's slot centres are
  -- (100 + 24c, 44 + 24r) on a wallpaper drawn at (80, 16)
  local function slotCentre(slot)
    return 20 + ((slot - 1) % 6) * 24, 28 + math.floor((slot - 1) / 6) * 24
  end

  return {
    TILE_W = TILE_W,
    TILE_H = TILE_H,
    boxes = boxes,
    windowSize = windowSize,
    layout = layout,
    tileOrigin = tileOrigin,
    slotCentre = slotCentre,
  }
end
