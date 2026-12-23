-- ALL BOXES: what it looks like
return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local PcChrome = require("src.ui.game3.pc_chrome")
  local Pokemon = require("src.core.game3.pokemon")
  local RomText = require("src.core.game3.rom_text")
  local StorageMod = require("src.core.game3.storage")
  local Window = require("src.ui.game3.window")
  local pc = lib("gen3/state")
  local chrome = lib("gen3/chrome")
  local art, skin, tinted = chrome.art, chrome.skin, chrome.tinted
  local menuLib = lib("gen3/menu")
  local active, drawPopup = menuLib.active, menuLib.drawPopup
  local session = menuLib.session
  local layoutLib = lib("gen3/layout")
  local TILE_H, TILE_W = layoutLib.TILE_H, layoutLib.TILE_W
  local boxes, layout = layoutLib.boxes, layoutLib.layout
  local slotCentre, tileOrigin = layoutLib.slotCentre, layoutLib.tileOrigin
  local viewLib = lib("gen3/view")
  local statTable = lib("gen3/stat_table")
  local closeView, hidePad = viewLib.closeView, viewLib.hidePad

  -- the bar's contents in its own 128x36 units (pc_chrome.lua
  -- drawLeftDataPanel prints the same fields, in the same fonts)
  local FrlgFont = require("src.ui.game3.frlg_font")
  local ItemsData = require("src.core.game3.items_data")
  -- Plays the front animation once per Pokemon, as the cart's summary does
  -- (rse/summary_menu.lua watchMonAnim). FireRed/LeafGreen have no such data.
  local cardAnim = {}
  local function animatedPic(mon, cx, cy, front)
    local okA, MonAnim = pcall(require, "src.core.game3.mon_anim")
    if not (okA and MonAnim.enabled and MonAnim.enabled()) then return false end
    local now = love.timer.getTime()
    if cardAnim.mon ~= mon then
      local egg = Pokemon.isEgg(mon)
      local sp = egg and Pokemon.SPECIES_EGG or tonumber(Pokemon.speciesOf(mon)) or 0
      local sprite = MonAnim.newSprite(sp, { affineMode = "off", hFlip = false })
      sprite.data[0] = sp
      sprite.callback = function(sp_)
        sp_.data[1] = 1
        MonAnim.summary(sp_, sp, egg)
      end
      cardAnim = { mon = mon, sprite = sprite, last = now }
    end
    local steps = math.min(8, math.floor((now - cardAnim.last) * 60))
    for _ = 1, steps do MonAnim.step(cardAnim.sprite, true) end
    cardAnim.last = cardAnim.last + steps / 60
    local pic = MonAnim.framePic(Pokemon.monPicSpecies(mon), cardAnim.sprite.frame, Pokemon.isShiny(mon)) or front
    love.graphics.setColor(1, 1, 1, 1)
    MonAnim.draw(cardAnim.sprite, pic.image, cx, cy)
    return true
  end

  local function drawCard(mon)
    -- the front picture on the screen, centred as the cart centres it
    local pic = Pokemon.monFrontPic(mon, nil, "box")
    if pic and pic.image then
      local okD, drawn = pcall(animatedPic, mon, 36, 36, pic)
      if not (okD and drawn) then
        local pw, ph = pic.image:getDimensions()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(pic.image, 36 - pw / 2, 36 - ph / 2)
      end
    end
    local text, male, female = PcChrome.textColors()
    if Pokemon.isEgg(mon) then
      FrlgFont.draw(RomText.plain("gText_EggNickname"), 76, 8, { colors = text })
      return
    end
    local okN, nick = pcall(Pokemon.displayMonName, mon)
    FrlgFont.draw(FrlgFont.truncate(okN and nick or "", 10), 76, 8, { colors = text })
    local okG, g = pcall(Pokemon.gender, Pokemon.speciesOf(mon), mon.personality)
    local x = 76
    if okG and (g == "M" or g == "F" or g == "male" or g == "female") then
      local m = (g == "M" or g == "male")
      FrlgFont.draw(m and "♂" or "♀", x, 24, { colors = m and male or female })
      x = x + 10
    end
    FrlgFont.draw("{LV_2}" .. tostring(mon.level or "?"), x, 24, { colors = text })
    local held = mon.heldItem or mon.item
    if held and held > 0 then
      local name = ItemsData.displayName(held)
      if name and name ~= "" and name ~= "NONE" then
        FrlgFont.draw(FrlgFont.truncate(name, 10), 76, 40, { small = true, colors = text })
      end
    end
    local img = PcChrome._markingsImg
    if img then
      local m = (tonumber(mon.markings) or 0) % 16
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, love.graphics.newQuad(0, m * 8, 32, 8, img:getDimensions()), 76, 56)
    end
  end

  -- a front picture centred on (x, y), at the size of a slot
  local function drawPic(mon, x, y)
    local pic = mon and Pokemon.monFrontPic(mon, nil, "box")
    if not (pic and pic.image) then return end
    -- the creature in a 64x64 picture is about 48 across: that fills the cell
    local pw, ph = pic.image:getDimensions()
    local k = 24 / 48
    love.graphics.draw(pic.image, x - pw * k / 2, y - ph * k / 2, 0, k, k)
  end

  local function drawIcon(mon, x, y)
    local icon = mon and Pokemon.monIcon(mon)
    if not (icon and icon.image) then return end
    local q = icon.quads and icon.quads[0]
    if q then love.graphics.draw(icon.image, q, x - 16, y - 16)
    else love.graphics.draw(icon.image, x - 16, y - 16) end
  end

  -- A 96x96 picture of a framed square: corners drawn as they are, edges
  -- stretched from a one-pixel slice, the skin's backdrop tile inside.
  local FRAME, CORNER = 96, 14
  local quads9 = {}
  local function quad(img, x, y, w, h)
    local key = table.concat({ x, y, w, h }, ",")
    if not quads9[key] then quads9[key] = love.graphics.newQuad(x, y, w, h, img:getDimensions()) end
    return quads9[key]
  end
  local function drawFrame(img, w, h, k, ts)
    local c, mid = CORNER * k, FRAME / 2
    local tile = PcChrome._bgImg
    if tile then
      -- at the boxes' own scale: a one-unit motif is noise on a wide screen
      local tw, th = tile:getDimensions()
      for y = 0, h, th * ts do
        for x = 0, w, tw * ts do love.graphics.draw(tile, x, y, 0, ts, ts) end
      end
    end
    local span, spanH = (w - 2 * c), (h - 2 * c)
    love.graphics.draw(img, quad(img, mid, 0, 1, CORNER), c, 0, 0, span, k)
    love.graphics.draw(img, quad(img, mid, FRAME - CORNER, 1, CORNER), c, h - c, 0, span, k)
    love.graphics.draw(img, quad(img, 0, mid, CORNER, 1), 0, c, 0, k, spanH)
    love.graphics.draw(img, quad(img, FRAME - CORNER, mid, CORNER, 1), w - c, c, 0, k, spanH)
    local e = FRAME - CORNER
    love.graphics.draw(img, quad(img, 0, 0, CORNER, CORNER), 0, 0, 0, k, k)
    love.graphics.draw(img, quad(img, e, 0, CORNER, CORNER), w - c, 0, 0, k, k)
    love.graphics.draw(img, quad(img, 0, e, CORNER, CORNER), 0, h - c, 0, k, k)
    love.graphics.draw(img, quad(img, e, e, CORNER, CORNER), w - c, h - c, 0, k, k)
  end

  local CARD = { bg = { 148 / 255, 148 / 255, 173 / 255 }, line = { 82 / 255, 82 / 255, 90 / 255 } }
  local function cardColours() return skin().card or CARD end

  local function partyMons() return session() and session().party or {} end

  -- the cart's pointer, closed on a Pokemon when there is one in hand
  local function drawPointer(x, y)
    local img = PcChrome._cursorImg
    if not img then return end
    love.graphics.setColor(1, 1, 1, 1)
    local frame = pc.view.hand and 3 or 0
    love.graphics.draw(img, love.graphics.newQuad(0, frame * 32, 32, 32, img:getDimensions()), x, y)
  end

  -- the Pokemon in hand, else the one under the cursor
  local function shownMon(list)
    local view = pc.view
    if view.hand then return view.hand.mon end
    if view.where == "party" then return partyMons()[view.pslot] end
    local box = list[view.box]
    return box and box.mons[view.slot]
  end

  local function drawDataCard(bar, mon)
    love.graphics.push()
    love.graphics.translate(bar.x, bar.y)
    love.graphics.scale(bar.s, bar.s)
    local card = cardColours()
    love.graphics.setColor(card.line[1], card.line[2], card.line[3], 1)
    love.graphics.rectangle("fill", 0, 0, bar.w, bar.h, 3, 3)
    love.graphics.setColor(card.bg[1], card.bg[2], card.bg[3], 1)
    love.graphics.rectangle("fill", 1, 1, bar.w - 2, bar.h - 2, 2, 2)
    -- the screen: the panel's own (the skin's, or the cart's), 64x64
    local panel = PcChrome._frameImg
    if panel then
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(panel, love.graphics.newQuad(8, 16, 64, 64, panel:getDimensions()), 4, 4)
    end
    if bar.stats == "beside" then statTable.draw(mon, 172, 4, true)
    elseif bar.stats then statTable.draw(mon, 4, 72, false) end
    if mon then pcall(drawCard, mon) end
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
  end

  -- six cells in a row, with the cursor and the hand when they are there
  local function drawPartyRow(row)
    local view, party, card = pc.view, partyMons(), cardColours()
    love.graphics.push()
    love.graphics.translate(row.x, row.y)
    love.graphics.scale(row.s, row.s)
    love.graphics.setColor(card.line[1], card.line[2], card.line[3], 1)
    love.graphics.rectangle("fill", 0, 0, 176, 32, 3, 3)
    for i = 1, 6 do
      local cx = 4 + (i - 1) * 28
      love.graphics.setColor(card.bg[1], card.bg[2], card.bg[3], 1)
      love.graphics.rectangle("fill", cx, 2, 26, 28, 2, 2)
      love.graphics.setColor(1, 1, 1, 1)
      drawIcon(party[i], cx + 13, 16)
    end
    if view.where == "party" then
      local cx = 4 + (view.pslot - 1) * 28 + 13
      love.graphics.setColor(1, 1, 1, 0.9)
      love.graphics.setLineWidth(2 / row.s)
      love.graphics.rectangle("line", cx - 13, 2, 26, 28)
      if view.hand then love.graphics.setColor(1, 1, 1, 1); drawIcon(view.hand.mon, cx, 12) end
      drawPointer(cx - 16, -14)
    end
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
  end

  -- the box the cursor is in: its outline, what is in hand, the pointer
  local function drawBoxCursor(scale, drawMon)
    local view = pc.view
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.setLineWidth(2 / scale)
    love.graphics.rectangle("line", -1, -1, TILE_W + 2, TILE_H + 2)
    local cx, cy = slotCentre(view.slot)
    if view.where == "header" then cx, cy = 80, 14 end
    if view.hand and not view.dragX then
      love.graphics.setColor(1, 1, 1, 1)
      drawMon(view.hand.mon, cx, cy - 8)
    end
    drawPointer(cx - 16, cy - 12 - 16 - (view.hand and 4 or 0))
  end

  local function drawBox(L, b, box, walda)
    local ox, oy = tileOrigin(L, b)
    love.graphics.push()
    love.graphics.translate(ox, oy)
    love.graphics.scale(L.s, L.s)
    love.graphics.setScissor(ox, oy, math.ceil(TILE_W * L.s), math.ceil(TILE_H * L.s))
    love.graphics.push()
    love.graphics.translate(-80, -16)
    PcChrome.drawWallpaper(box.wallpaper or 1, walda)
    love.graphics.pop()
    love.graphics.setScissor()
    love.graphics.setColor(1, 1, 1, 1)

    local count = 0
    for slot = 1, StorageMod.IN_BOX_COUNT do if box.mons[slot] then count = count + 1 end end
    local name = string.format("%s  %d/%d", box.name or ("BOX " .. b), count, StorageMod.IN_BOX_COUNT)
    local okW, width = pcall(FrlgFont.measure, name)
    Window.printPx(name, 80 - math.floor((okW and width or 40) / 2), 4)

    -- Zoomed in, a cell is battle-picture size; below that, the party icon.
    local pics = (pc.view.zoom or 0) > 0 or 24 * L.s >= 64
    local drawMon = pics and drawPic or drawIcon
    for slot = 1, StorageMod.IN_BOX_COUNT do
      local cx, cy = slotCentre(slot)
      love.graphics.setColor(1, 1, 1, 1)
      drawMon(box.mons[slot], cx, cy)
      if pc.view.many and pc.view.many[b * 100 + slot] then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", cx + 3, cy + 3, 8, 8)
        love.graphics.setColor(1, 0.85, 0.2, 1)
        love.graphics.rectangle("fill", cx + 4, cy + 4, 6, 6)
      end
    end
    if b == pc.view.box and pc.view.where ~= "party" then drawBoxCursor(L.s, drawMon) end
    love.graphics.pop()
  end

  -- the title strip, inside the frame's top edge: page, what A does, the keys
  local function drawTitle(L, pages)
    local view = pc.view
    love.graphics.push()
    love.graphics.translate(L.border + 4 * L.k, L.border)
    love.graphics.scale(L.kb, L.kb)
    love.graphics.setColor(1, 1, 1, 1)
    local hint
    if view.where == "header" then hint = "A: BOX MENU"
    elseif view.hand then hint = "A: PUT DOWN"
    else hint = "A: PICK UP" end
    local line = string.format("ALL BOXES %d/%d   %s   START: PARTY   B: BACK", view.page + 1, pages, hint)
    if view.many then
      local n = 0
      for _ in pairs(view.many) do n = n + 1 end
      line = ("MOVE MANY: %s   A: TICK   START: MOVE HERE   B: END"):format(view.said or n .. " TICKED")
    end
    -- smaller rather than cut off, on a narrow screen
    local okW, width = pcall(FrlgFont.measure, line)
    local room = (L.w - 2 * L.border - 8 * L.k) / L.kb
    if okW and width and width > room then love.graphics.scale(room / width, room / width) end
    -- printPx clips at the cart's 240 by default: give it the line's width
    Window.printPx(line, 0, 0, { maxWidth = math.max(room, (okW and width or 0) + 8) })
    love.graphics.pop()
  end

  -- the Pokemon a finger is carrying
  local function drawDragged(L)
    local view = pc.view
    if not (view.hand and view.dragX) then return end
    local scale = math.max(2, L.s)
    love.graphics.push()
    love.graphics.translate(view.dragX, view.dragY)
    love.graphics.scale(scale, scale)
    love.graphics.setColor(1, 1, 1, 1)
    drawIcon(view.hand.mon, 0, -10)
    love.graphics.pop()
  end

  -- through the skin's recolour
  local function drawButtons(L)
    local sheet = art("assets/gen3_ui/buttons.png")
    if not sheet then return end
    local sw, sh = sheet:getDimensions()
    tinted(function()
      love.graphics.setColor(1, 1, 1, 1)
      for _, btn in ipairs(L.buttons) do
        if btn.id == "prev" or btn.id == "next" then
          local q = love.graphics.newQuad(btn.id == "prev" and 0 or 24, 0, 24, 24, sw, sh)
          love.graphics.draw(sheet, q, btn.x, btn.y, 0, btn.w / 24, btn.h / 24)
        else
          local img = btn.id == "party" and PcChrome._buttonPartyImg or PcChrome._buttonCloseImg
          if img then love.graphics.draw(img, btn.x, btn.y, 0, btn.s, btn.s) end
        end
      end
    end)
  end

  local function drawView(vp)
    local w, h = vp.width, vp.height
    local L = layout(w, h)
    local list = boxes()
    local walda = session() and session().waldaPhrase
    love.graphics.setColor(0.04, 0.05, 0.08, 1)
    love.graphics.rectangle("fill", 0, 0, w, h)
    local frame = art("assets/gen3_ui/frame_" .. skin().id .. ".png")
    if frame then
      love.graphics.setColor(1, 1, 1, 1)
      drawFrame(frame, w, h, L.k, math.max(L.k, math.floor(L.s + 0.5)))
    end
    if L.bar then drawDataCard(L.bar, shownMon(list)) end
    if L.party then drawPartyRow(L.party) end
    local first = pc.view.page * L.per + 1
    for b = first, math.min(#list, first + L.per - 1) do drawBox(L, b, list[b], walda) end
    drawTitle(L, math.ceil(#list / L.per))
    drawDragged(L)
    drawButtons(L)
    love.graphics.setColor(1, 1, 1, 1)
  end

  mod.hooks:wrap("render.hud", function(next, game, vp)
    pc.game = game or pc.game
    next(game, vp)
    if pc.view and BoxStorageUI.open and vp then
      local ok, err = pcall(drawView, vp)
      if not ok then
        love.graphics.setScissor()
        if mod.log then pcall(function() mod.log:warn("all boxes: " .. tostring(err)) end) end
      end
    elseif pc.view and not BoxStorageUI.open then
      closeView()
    elseif pc.resume and vp and BoxStorageUI.open and active() then
      -- A box's menu opened from ALL BOXES stays in it: the view underneath and
      -- the list window where the cart's own screen would show it.
      hidePad(true)
      local ok, err = pcall(function()
        pc.view = pc.resume
        local okV, errV = pcall(drawView, vp)
        pc.view = nil
        if not okV then error(errV, 0) end
        local Display = require("src.core.game3.display")
        local sx, ox, oy, _, _, sy = Display.fit(vp.width, vp.height)
        love.graphics.push()
        love.graphics.translate(ox, oy)
        love.graphics.scale(sx, sy or sx)
        local okP, errP = pcall(drawPopup)
        love.graphics.pop()
        if not okP then error(errP, 0) end
      end)
      pc.view = nil
      if not ok then
        love.graphics.setScissor()
        if mod.log then pcall(function() mod.log:warn("box menu: " .. tostring(err)) end) end
      end
    elseif pc.resume and BoxStorageUI.open then
      -- a row the cart runs on its own screen (JUMP, NAME): the pad is back
      hidePad(false)
    end
  end)
end
