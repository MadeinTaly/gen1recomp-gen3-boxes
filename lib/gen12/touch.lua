-- TOUCH: taps, drags and pinches on the box screen. A pointer that begins on a
-- virtual control belongs to the pad and never reaches this hook.
return function(mod, lib)
  local settings = lib("gen12/settings")

  local TAP_SLOP = 12
  local DRAG_STEP = 40   -- travel that turns a drag into one box
  local DRAG_MAX = 3     -- a teleported pointer arrives as one huge delta
  local PINCH_STEP = 48

  local live = nil       -- the grid on screen
  local fingers, pinch = {}, nil

  local function count()
    local n = 0
    for _ in pairs(fingers) do n = n + 1 end
    return n
  end

  local function onTop(game)
    if not live then return false end
    local ok, top = pcall(function() return game.stack:top() end)
    return ok and top == live
  end

  local function gapBetween(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
  end

  local function beginPinch()
    if pinch or count() < 2 then return end
    local ids = {}
    for id in pairs(fingers) do ids[#ids + 1] = id end
    local gap = gapBetween(fingers[ids[1]], fingers[ids[2]])
    if gap < 16 then return end
    pinch = { a = ids[1], b = ids[2], gap = gap }
  end

  -- true when the pinch changed GRID
  local function updatePinch()
    if not pinch then return false end
    local a, b = fingers[pinch.a], fingers[pinch.b]
    if not (a and b) then pinch = nil; return false end
    local gap = gapBetween(a, b)
    local moved = gap - pinch.gap
    if math.abs(moved) < PINCH_STEP then return false end
    pinch.gap = gap
    if not settings.setGridChoice(moved > 0 and "big" or "classic") then return false end
    -- fewer panels may fit now: keep the cursor on one that is on screen
    live.focusBox(live.game.save.currentBox)
    return true
  end

  -- True when the drag scrolled something. Both axes are offered; the screen
  -- decides which one its layout scrolls.
  local function drag(f)
    local dx, dy = f.x - f.x0, f.y - f.y0
    local axis = (math.abs(dy) > math.abs(dx)) and "y" or "x"
    local travel = (axis == "y") and dy or dx
    local steps = math.min(DRAG_MAX, math.floor(math.abs(travel) / DRAG_STEP))
    if steps == 0 then return false end
    f.x0, f.y0 = f.x, f.y
    local scrolled = false
    for _ = 1, steps do
      if live.touchScroll(travel > 0 and -1 or 1, axis) then scrolled = true end
    end
    return scrolled
  end

  local function moved(f, ev)
    f.x, f.y = live.toUI(ev.gameX, ev.gameY)
    if math.abs(f.x - f.x0) > TAP_SLOP or math.abs(f.y - f.y0) > TAP_SLOP then
      f.moved = true
    end
    if count() < 2 then return drag(f) end
    beginPinch()
    return updatePinch()
  end

  local function forget(id)
    fingers[id] = nil
    if pinch and (id == pinch.a or id == pinch.b) then pinch = nil end
  end

  local function isLift(ev) return ev.phase == "released" or ev.phase == "cancelled" end

  local function lifted(f, ev)
    local wasPinch = pinch ~= nil
    forget(ev.id)
    if ev.phase == "cancelled" or f.moved or wasPinch then return false end
    local slot, panel = live.hitAt(f.x, f.y)
    return slot ~= nil and live.touchTap(slot, panel)
  end

  mod.hooks:wrap("input.pointer", function(next, game, ev)
    if not (ev and settings.touchOn() and onTop(game)) then
      -- lifted over another screen: left here, it would turn every later tap
      -- into the second finger of a pinch
      if ev and isLift(ev) then forget(ev.id) end
      return next(game, ev)
    end

    if ev.phase == "pressed" then
      if not ev.insideGame then return next(game, ev) end
      -- window units onto this screen's own surface
      local x, y = live.toUI(ev.gameX, ev.gameY)
      fingers[ev.id] = { x = x, y = y, x0 = x, y0 = y, moved = false }
      beginPinch()
      return next(game, ev)
    end

    local f = fingers[ev.id]
    if f and ev.phase == "moved" and moved(f, ev) then return true end
    if f and isLift(ev) and lifted(f, ev) then
      return true
    end
    return next(game, ev)
  end)

  return { watch = function(screen) live = screen end }
end
