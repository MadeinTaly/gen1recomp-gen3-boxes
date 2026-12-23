return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local pc = lib("gen3/state")
  local option = lib("gen3/options").option
  local menuLib = lib("gen3/menu")
  local active, listFor = menuLib.active, menuLib.listFor
  local preview = menuLib.preview
  local layoutLib = lib("gen3/layout")
  local boxes, layout = layoutLib.boxes, layoutLib.layout
  local windowSize = layoutLib.windowSize
  local viewLib = lib("gen3/view")
  local act, aim, hitAt = viewLib.act, viewLib.aim, viewLib.hitAt
  local turnPage, viewTap = viewLib.turnPage, viewLib.viewTap
  local zoom = viewLib.zoom

  -- ------- touch and wheel
  --
  -- A tap moves the cart's cursor there and presses A, so picking up, dropping,
  -- menus and messages all stay the cart's.
  local function key(name)
    return { wasPressed = function(_, k) return k == name end }
  end
  local function press(name) BoxStorageUI.handleInput(key(name)) end

  local function toFrame(ev)
    local okD, Display = pcall(require, "src.core.game3.display")
    local okV, Viewport = pcall(require, "src.render.GameViewport")
    if not (okD and okV) then return nil end
    local w, h = Viewport.dimensions()
    local sx, ox, oy, _, _, sy = Display.fit(w, h)
    if not sx then return nil end
    local x, y = (ev.gameX - ox) / sx, (ev.gameY - oy) / (sy or sx)
    if x < 0 or y < 0 or x >= 240 or y >= 160 then return nil end
    return x, y
  end

  -- storage_presentation.lua iconCoords: box slots centred on
  -- (100 + 24*col, 44 + 24*row), party slot 1 on (104, 64), 2-6 on
  -- (152, 16 + 24*(slot-2)); CANCEL under them
  local function slotAt(x, y)
    local col, row = math.floor((x - 88) / 24), math.floor((y - 32) / 24)
    if col >= 0 and col < 6 and row >= 0 and row < 5 then return row * 6 + col + 1 end
  end
  local function partyAt(x, y)
    if math.abs(x - 104) <= 14 and math.abs(y - 64) <= 14 then return 1 end
    if math.abs(x - 152) <= 14 then
      local slot = math.floor((y - 4) / 24) + 2
      if slot >= 2 and slot <= 7 then return slot end
    end
  end

  local function tapList(x, y)
    local entries = listFor(pc.list)
    if pc.list == "menu" then
      local i = math.floor((y - 24) / menuLib.menuPitch(#entries)) + 1
      if x >= 40 and x < 136 and i >= 1 and i <= #entries then pc.cursor = i; press("a") else press("b") end
      return
    end
    local i = math.floor((y - 32) / 14) + 1
    if x >= 40 and x < 152 and i >= 1 and i <= math.min(4, #entries) then
      pc.cursor = ((pc.cursor or 1) - 1 + i - 1) % #entries + 1
      preview()
      press("a")
    else
      press("b")
    end
  end

  local function tap(x, y)
    if pc.newsPage then return press("a") end
    if active() then return tapList(x, y) end
    local mode = BoxStorageUI.mode
    if mode == "browse" then
      if y < 16 then
        BoxStorageUI.cursorSlot = x < 172 and -10 or -20; press("a")
      elseif y < 40 then
        if x < 104 then press("l") elseif x >= 216 then press("r")
        else BoxStorageUI.cursorSlot = 0; press("a") end
      else
        local s = slotAt(x, y)
        if s then BoxStorageUI.cursorSlot = s; press("a") end
      end
    elseif mode == "party_drawer" then
      local s = partyAt(x, y)
      if s then BoxStorageUI.partyCursor = s; press("a") elseif x < 80 then press("b") end
    else
      -- action menus, box pickers and messages: the cart's A
      press("a")
    end
  end

  local fingers, pinch = {}, nil
  local SLOP = 12

  local function count() local n = 0 for _ in pairs(fingers) do n = n + 1 end return n end
  local function spread()
    local a, b
    for _, f in pairs(fingers) do if not a then a = f elseif not b then b = f end end
    if not (a and b) then return nil end
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
  end

  -- Carried onto a PAGE button: the next page, once per visit, so a Pokemon can
  -- be dragged to a box that is not on screen.
  local function carry(f)
    pc.view.dragX, pc.view.dragY = f.x, f.y
    local over = hitAt(f.x, f.y)
    over = over and over.kind == "button" and (over.id == "prev" or over.id == "next") and over.id or nil
    if over and over ~= f.over then turnPage(over == "prev" and -1 or 1, true) end
    f.over = over
  end

  -- Turns the page on either axis: dragging the content up or left shows what
  -- comes after it.
  local function swipe(f)
    local dx, dy = f.x - (f.sx or f.x0), f.y - (f.sy or f.y0)
    local travel = math.abs(dy) > math.abs(dx) and dy or dx
    local w, h = windowSize()
    if math.abs(travel) < math.min(w, h) / 4 then return end
    f.sx, f.sy = f.x, f.y
    if math.ceil(#boxes() / layout(w, h).per) > 1 then turnPage(travel < 0 and 1 or -1, true) end
  end

  local function pinchZoom()
    local d = spread()
    if not (d and pinch.d and pinch.d > 0) then return end
    local ratio = d / pinch.d
    if ratio > 1.3 then zoom(1); pinch.d = d
    elseif ratio < 0.77 then zoom(-1); pinch.d = d end
  end

  local function fingerMoved(ev)
    local f = fingers[ev.id or "mouse"]
    if not f then return end
    f.x, f.y = ev.gameX, ev.gameY
    if math.abs(f.x - f.x0) > SLOP or math.abs(f.y - f.y0) > SLOP then f.moved = true end
    local alone = not pinch and count() == 1
    -- one finger leaving a Pokemon picks it up and carries it
    if f.moved and alone and not f.drag and not f.tried and not pc.view.hand and not pc.view.many
        and f.start and (f.start.kind == "box" or f.start.kind == "party") then
      f.tried = true
      aim(f.start); act()
      if pc.view.hand then f.drag = true end
    end
    if f.drag then carry(f)
    elseif f.moved and alone then swipe(f) end
    if pinch and count() == 2 then pinchZoom() end
  end

  local function forget(id)
    fingers[id] = nil
    if count() == 0 then pinch = nil end
  end

  local function fingerLifted(ev)
    local id = ev.id or "mouse"
    local f, wasPinch = fingers[id], pinch ~= nil
    forget(id)
    if f and f.drag then
      -- dropped on a slot: put down there; anywhere else: back where it was
      pc.view.dragX, pc.view.dragY = nil, nil
      local hit = ev.phase == "released" and hitAt(ev.gameX, ev.gameY)
      if hit and (hit.kind == "box" or hit.kind == "party") then aim(hit) else aim(f.start) end
      if pc.view.hand then act() end
      -- put back on a page the finger had left: the view goes with it
      pc.view.page = math.floor((pc.view.box - 1) / layout(windowSize()).per)
    elseif ev.phase == "released" and f and not f.moved and not wasPinch then
      viewTap(ev.gameX, ev.gameY)
    end
  end

  local function viewPointer(ev)
    if ev.phase == "pressed" then
      fingers[ev.id or "mouse"] = { x = ev.gameX, y = ev.gameY, x0 = ev.gameX, y0 = ev.gameY,
                                    start = hitAt(ev.gameX, ev.gameY) }
      if count() == 2 then pinch = { d = spread() } end
    elseif ev.phase == "moved" then
      fingerMoved(ev)
    elseif ev.phase == "released" or ev.phase == "cancelled" then
      fingerLifted(ev)
    end
  end

  local function touchOn() return option("touch", true) ~= false end

  -- A finger dragged on the cart's own screen scrolls what the wheel scrolls,
  -- through the same presses as the keys. Lists step per row, boxes per swipe.
  local DRAG_SLOP, DRAG_ROW, DRAG_BOX = 6, 14, 32
  local cartFinger

  local function cartDrag(f, x, y)
    local dx, dy = x - f.ax, y - f.ay
    local vertical = math.abs(dy) > math.abs(dx)
    local travel = vertical and dy or dx
    local browse = not pc.newsPage and not active() and BoxStorageUI.mode == "browse"
    local step = (browse or pc.newsPage) and DRAG_BOX or DRAG_ROW
    if math.abs(travel) < step then return end
    f.ax, f.ay = x, y
    local forward = travel < 0
    if pc.newsPage then
      press(forward and "right" or "left")
    elseif browse then
      -- under a finger the cart's box-change sound is silenced
      local Audio = require("src.core.game3.audio")
      local playSe = Audio.playSe
      Audio.playSe = function() end
      local ok, err = pcall(press, forward and "r" or "l")
      Audio.playSe = playSe
      if not ok then error(err, 0) end
    elseif vertical then
      press(forward and "down" or "up")
    elseif not active() then
      press(forward and "right" or "left")
    end
  end

  mod.hooks:wrap("input.pointer", function(next, game, ev)
    -- Lifted after the view closed: left here, it would turn every later tap
    -- into the second finger of a pinch.
    if ev and not pc.view and (ev.phase == "released" or ev.phase == "cancelled") then
      forget(ev.id or "mouse")
    end
    if not touchOn() then return next(game, ev) end
    if pc.view and BoxStorageUI.open and ev then
      -- two fingers pinching zoom, one lifted where it went down is a tap
      local ok, err = pcall(viewPointer, ev)
      if not ok and mod.log then pcall(function() mod.log:warn("tap: " .. tostring(err)) end) end
      return true
    end
    if not (BoxStorageUI.open and ev) then
      cartFinger = nil
      return next(game, ev)
    end
    local p = BoxStorageUI._presentation
    if ev.phase == "pressed" then
      local x, y = toFrame(ev)
      cartFinger = x and { id = ev.id, x0 = x, y0 = y, ax = x, ay = y } or nil
      return next(game, ev)
    end
    local f = cartFinger
    if ev.phase == "moved" then
      if not (f and f.id == ev.id) then return next(game, ev) end
      local x, y = toFrame(ev)
      if not x then return true end
      if math.abs(x - f.x0) > DRAG_SLOP or math.abs(y - f.y0) > DRAG_SLOP then f.moved = true end
      if f.moved and not (p and p:busy()) then
        local ok, err = pcall(cartDrag, f, x, y)
        if not ok and mod.log then pcall(function() mod.log:warn("drag: " .. tostring(err)) end) end
      end
      return true
    end
    if f and f.id == ev.id then cartFinger = nil end
    if ev.phase ~= "released" or ev.insideGame == false then return next(game, ev) end
    -- a finger that scrolled is not a tap
    if f and f.id == ev.id and f.moved then return true end
    if p and p:busy() then return true end
    local x, y = toFrame(ev)
    if not x then return next(game, ev) end
    local ok, err = pcall(tap, x, y)
    if not ok and mod.log then pcall(function() mod.log:warn("tap: " .. tostring(err)) end) end
    return true
  end)

  return {
    press = press,
    touchOn = touchOn,
  }
end
