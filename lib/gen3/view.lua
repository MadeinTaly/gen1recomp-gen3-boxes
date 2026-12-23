-- ALL BOXES: what it does
return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local RsStorage = require("src.ui.game3.rs.storage_policy")
  local StorageMod = require("src.core.game3.storage")
  local pc = lib("gen3/state")
  local soundLib = lib("gen3/sound")
  local cry, refuse, se = soundLib.cry, soundLib.refuse, soundLib.se
  local menuLib = lib("gen3/menu")
  local session = menuLib.session
  local layoutLib = lib("gen3/layout")
  local TILE_H, TILE_W = layoutLib.TILE_H, layoutLib.TILE_W
  local boxes, layout = layoutLib.boxes, layoutLib.layout
  local tileOrigin, windowSize = layoutLib.tileOrigin, layoutLib.windowSize

  local padWas  -- the on-screen pad's `enabled` before the view hid it

  local function hidePad(hide)
    local tc = pc.game and pc.game.touchControls
    if not tc then return end
    if hide then
      if padWas == nil then padWas = tc.enabled == nil and "nil" or tc.enabled end
      tc.enabled = false
      pcall(function() tc:reset() end)
    elseif padWas ~= nil then
      if padWas == "nil" then tc.enabled = nil else tc.enabled = padWas end
      padWas = nil
    end
  end

  function pc.openView()
    if BoxStorageUI.holdingMon then return end
    pc.resume = nil
    local _, storage = boxes()
    local b = storage and storage.currentBox or 1
    local okR, kept = pcall(function() return mod.save:get("allBoxes") end)
    kept = okR and type(kept) == "table" and kept or {}
    pc.view = { box = b, slot = 1, zoom = tonumber(kept.zoom) or 0, showParty = kept.showParty == true }
    pc.view.page = math.floor((b - 1) / layout(windowSize()).per)
    hidePad(true)
    se("SE_SELECT")
  end

  -- where the cursor is: a box slot, or a party slot when the row is shown
  local function here()
    if pc.view.where == "party" then return "party", pc.view.pslot, nil end
    return "box", pc.view.slot, pc.view.box
  end

  local function closeView()
    local main = pc.view and pc.view.main
    local h = pc.view and pc.view.hand
    -- a Pokemon still in hand goes back where it came from, or wherever the
    -- cart's own restoreHeldMon finds room
    -- No room (a mail carrier with a full party and full boxes): stay open, as
    -- the cart's own close does, rather than drop the mon.
    if h then
      local ok, placed = pcall(StorageMod.restoreHeldMon, session(), h.mon, h.origin)
      if not (ok and placed) then refuse(); return end
    end
    -- the cart's screen comes back on the box the cursor was in
    local _, storage = boxes()
    if storage and pc.view then storage.currentBox = pc.view.box end
    pc.view = nil
    hidePad(false)
    se("SE_SELECT")
    if main and BoxStorageUI.open then
      -- the cart's own CLOSE BOX: its exit animation and its rules
      BoxStorageUI.mode, BoxStorageUI.cursorSlot = "browse", -20
      BoxStorageUI.handleInput({ wasPressed = function(_, k) return k == "a" end })
    end
  end

  -- The view steps aside for the cart's own box menu and resumeView brings it
  -- back once the cart is browsing again.
  local function openBoxMenu(b)
    if pc.view.hand then
      refuse()
      return
    end

    pc.resume = { page = pc.view.page, box = b, slot = pc.view.slot, showParty = pc.view.showParty,
               zoom = pc.view.zoom, where = "header", main = pc.view.main }
    local _, storage = boxes()
    if storage then storage.currentBox = b end
    pc.view = nil
    BoxStorageUI.cursorSlot, BoxStorageUI.mode, BoxStorageUI.boxMenuCursor = 0, "box_menu", 1
    se("SE_SELECT")
  end

  local function remember()
    pcall(function()
      mod.save:set("allBoxes", { zoom = pc.view.zoom or 0, showParty = pc.view.showParty == true })
    end)
  end

  local function toggleParty()
    pc.view.showParty = not pc.view.showParty
    pc.view.where, pc.view.pslot = pc.view.showParty and "party" or nil, 1
    remember()
    se("SE_SELECT")
  end

  -- ------- MOVE MANY: A ticks, START (or a box's name) moves, B ends it
  local tools = lib("gen3/tools")
  function pc.startMany()
    menuLib.close("browse")
    if pc.resume then pc.view, pc.resume = pc.resume, nil; hidePad(true) else pc.openView() end
    if pc.view then pc.view.where, pc.view.many, pc.view.said = nil, {}, nil end
  end
  local function moveTicked()
    local moved
    pc.view.said, moved = tools.moveMany(session(), pc.view.many, pc.view.box)
    if not moved then return refuse() end
    pc.view.many = {}
    se("SE_BAG_POCKET")
  end
  local function tick()
    local _, storage = boxes()
    local key = pc.view.box * 100 + pc.view.slot
    if pc.view.where == "party" or not storage.boxes[pc.view.box].mons[pc.view.slot] then return refuse() end
    pc.view.many[key], pc.view.said = not pc.view.many[key] or nil, nil
    se("SE_SELECT")
  end

  local function act()
    if pc.view.many then
      if pc.view.where == "header" then return moveTicked() end
      return tick()
    end
    if pc.view.where == "header" then return openBoxMenu(pc.view.box) end
    local s = session()
    local loc, slot, boxId = here()
    if pc.view.hand then
      local held = pc.view.hand.mon
      -- Ruby/Sapphire's own refusals (box_storage_ui.lua place_held)
      if RsStorage.matches(s) then
        if loc == "box" and RsStorage.hasMail(held) then return refuse() end
        if loc == "party" and not RsStorage.canReplaceParty(s, slot, held) then return refuse() end
      end
      local ok, target = StorageMod.placeHeldMon(s, held, loc, slot, boxId, nil)
      if not ok then return refuse() end
      cry(held)
      pc.view.hand = target and { mon = target, origin = { loc = loc, slot = slot, boxId = boxId } } or nil
      se("SE_BAG_POCKET")
    else
      if RsStorage.matches(s) and loc == "party" and not RsStorage.canRemoveParty(s, slot) then return refuse() end
      local mon, why = StorageMod.pickUpMon(s, loc, slot, boxId)
      if not mon then
        if why ~= "empty_slot" then refuse() end
        return
      end
      pc.view.hand = { mon = mon, origin = { loc = loc, slot = slot, boxId = boxId } }
      se("SE_SELECT")
    end
  end

  local function moveCursor(dx, dy)
    local L = layout(windowSize())
    local total = #boxes()
    if pc.view.where == "party" then
      if dx ~= 0 then pc.view.pslot = (pc.view.pslot - 1 + dx) % 6 + 1; se("SE_SELECT") end
      if dy > 0 then pc.view.where = nil; se("SE_SELECT") end
      return
    end
    if pc.view.where == "header" then
      local t = (pc.view.box - 1) % L.per
      if dy > 0 then pc.view.where = nil
      elseif dy < 0 and t < L.cols and pc.view.showParty then
        pc.view.where, pc.view.pslot = "party", math.min(6, (pc.view.slot - 1) % 6 + 1)
      elseif dx ~= 0 then
        local b = pc.view.box + dx
        if b < 1 or b > total then return end
        pc.view.box, pc.view.page = b, math.floor((b - 1) / L.per)
      else return end
      se("SE_SELECT")
      return
    end
    if dy < 0 and pc.view.slot <= 6 then
      pc.view.where = "header"
      se("SE_SELECT")
      return
    end
    local col, row = (pc.view.slot - 1) % 6 + dx, math.floor((pc.view.slot - 1) / 6) + dy
    local t = (pc.view.box - 1) % L.per
    local tc, tr = t % L.cols, math.floor(t / L.cols)
    if col < 0 then col, tc = 5, tc - 1 elseif col > 5 then col, tc = 0, tc + 1 end
    if row < 0 then row, tr = 4, tr - 1 elseif row > 4 then row, tr = 0, tr + 1 end
    local page, back = pc.view.page, (dx < 0 or dy < 0)
    local nt
    if tc < 0 or tc >= L.cols or tr < 0 or tr >= L.rows then
      -- off the page: the neighbouring page, same place in its grid
      page = page + (back and -1 or 1)
      nt = (tr % L.rows) * L.cols + (tc % L.cols)
    else
      nt = tr * L.cols + tc
    end
    local pages = math.ceil(total / L.per)
    page = page % pages
    local b = page * L.per + nt + 1
    if b > total then return end
    pc.view.page, pc.view.box, pc.view.slot = page, b, row * 6 + col + 1
    se("SE_SELECT")
  end

  -- one zoom step: fewer, bigger boxes (d > 0) or back towards all of them
  local function zoom(d)
    local before = layout(windowSize())
    local z = (pc.view.zoom or 0) + d
    if z < 0 then return end
    pc.view.zoom = z
    local after = layout(windowSize())
    if after.s == before.s and after.per == before.per then pc.view.zoom = z - d; return end
    pc.view.page = math.floor((pc.view.box - 1) / after.per)
    remember()
    se("SE_SELECT")
  end

  -- quiet: a page turned by a finger makes no sound
  local function turnPage(d, quiet)
    local L = layout(windowSize())
    local pages = math.ceil(#boxes() / L.per)
    pc.view.page = (pc.view.page + d) % pages
    pc.view.box = math.min(#boxes(), pc.view.page * L.per + 1)
    if not quiet then se("SE_SELECT") end
  end

  function pc.viewInput(input)
    if pc.view.many and input:wasPressed("start") then moveTicked()
    elseif pc.view.many and (input:wasPressed("b") or input:wasPressed("select")) then
      pc.view.many = nil
      se("SE_SELECT")
    elseif input:wasPressed("start") then toggleParty()
    elseif input:wasPressed("b") or input:wasPressed("select") then closeView()
    elseif input:wasPressed("a") then act()
    elseif input:wasPressed("l") then turnPage(-1)
    elseif input:wasPressed("r") then turnPage(1)
    elseif input:wasPressed("left") then moveCursor(-1, 0)
    elseif input:wasPressed("right") then moveCursor(1, 0)
    elseif input:wasPressed("up") then moveCursor(0, -1)
    elseif input:wasPressed("down") then moveCursor(0, 1) end
  end

  -- What is under a point of the window: a button, a party slot, a box's name
  -- or one of its slots.
  local function hitAt(wx, wy)
    local L = layout(windowSize())
    for _, btn in ipairs(L.buttons) do
      if wx >= btn.x and wy >= btn.y and wx < btn.x + btn.w and wy < btn.y + btn.h then
        return { kind = "button", id = btn.id }
      end
    end
    if L.party then
      local x, y = (wx - L.party.x) / L.party.s, (wy - L.party.y) / L.party.s
      if x >= 4 and x < 172 and y >= 0 and y < 32 then
        return { kind = "party", slot = math.floor((x - 4) / 28) + 1 }
      end
    end
    local first = pc.view.page * L.per + 1
    for b = first, math.min(#boxes(), first + L.per - 1) do
      local ox, oy = tileOrigin(L, b)
      local x, y = (wx - ox) / L.s, (wy - oy) / L.s
      if x >= 0 and y >= 0 and x < TILE_W and y < TILE_H then
        if y < 16 then return { kind = "header", box = b } end
        local col, row = math.floor((x - 8) / 24), math.floor((y - 16) / 24)
        if col >= 0 and col < 6 and row >= 0 and row < 5 then
          return { kind = "box", box = b, slot = row * 6 + col + 1 }
        end
        return nil
      end
    end
    return nil
  end

  -- the cursor onto what was hit (a slot or party slot)
  local function aim(hit)
    if hit.kind == "party" then pc.view.where, pc.view.pslot = "party", hit.slot
    else pc.view.where, pc.view.box, pc.view.slot = nil, hit.box, hit.slot end
  end

  function pc.resumeView()
    if pc.autoView and not pc.newsPage and BoxStorageUI.open
        and (BoxStorageUI.mode == "browse" or BoxStorageUI.mode == "party_drawer") then
      pc.autoView = false
      local deposit = BoxStorageUI.mode == "party_drawer"
      BoxStorageUI.mode, BoxStorageUI.drawerOpen = "browse", false
      pc.openView()
      if pc.view then
        pc.view.main = true
        -- DEPOSIT POKeMON opens on the party
        if deposit then pc.view.showParty, pc.view.where, pc.view.pslot = true, "party", 1 end
      end
      return
    end
    if not (pc.resume and BoxStorageUI.open and BoxStorageUI.mode == "browse") then return end
    pc.view, pc.resume = pc.resume, nil
    hidePad(true)
  end

  local function viewTap(wx, wy)
    local hit = hitAt(wx, wy)
    if not hit then return end
    if hit.kind == "button" then
      if hit.id == "prev" then turnPage(-1)
      elseif hit.id == "next" then turnPage(1)
      elseif hit.id == "party" then toggleParty()
      else closeView() end
    elseif hit.kind == "header" and pc.view.many then
      pc.view.where, pc.view.box = "header", hit.box
      moveTicked()
    elseif hit.kind == "header" then openBoxMenu(hit.box)
    else aim(hit); act() end
  end

  return {
    hidePad = hidePad,
    closeView = closeView,
    act = act,
    zoom = zoom,
    turnPage = turnPage,
    hitAt = hitAt,
    aim = aim,
    viewTap = viewTap,
  }
end
