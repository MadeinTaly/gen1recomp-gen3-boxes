-- The cart's PC: cries, healing, the START row and the wheel
return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local pc = lib("gen3/state")
  local option = lib("gen3/options").option
  local cry = lib("gen3/sound").cry
  local menuLib = lib("gen3/menu")
  local active, session = menuLib.active, menuLib.session
  local viewLib = lib("gen3/view")
  local zoom, hidePad = viewLib.zoom, viewLib.hidePad
  local touch = lib("gen3/touch")
  local press, touchOn = touch.press, touch.touchOn

  -- PLACE CRY on the cart's screen: a Pokemon was in hand before the cart
  -- handled the press and is not after it
  local inputBefore = BoxStorageUI.handleInput
  BoxStorageUI.handleInput = function(input)
    local held = BoxStorageUI.holdingMon
    local r = inputBefore(input)
    if held and BoxStorageUI.holdingMon == nil and not pc.view then cry(held) end
    return r
  end

  -- Game3:saveGame refuses while the cart holds a Pokemon; the one in ALL BOXES'
  -- hand is in no box either, and a save now would be without it
  local pendingBefore = BoxStorageUI.hasPendingMon
  BoxStorageUI.hasPendingMon = function()
    if BoxStorageUI.open and pc.view and pc.view.hand then return true end
    return pendingBefore()
  end

  -- Back to the title: what the hand held belongs to the session left behind,
  -- and closeView would put it in the next one loaded.
  local resetBox = BoxStorageUI.reset
  BoxStorageUI.reset = function(...)
    pc.view, pc.resume = nil, nil
    hidePad(false)
    return resetBox(...)
  end

  -- BOX HEALS: closing the PC rests everything in storage -- full HP,
  -- status cleared, PP restored -- through the cart's own Storage.fullHealMon
  local closeBox = BoxStorageUI.close
  BoxStorageUI.close = function(...)
    if option("heal", false) == true then
      pcall(function()
        local S = require("src.core.game3.storage")
        local storage = S.ensure(session())
        for _, bx in ipairs(storage and storage.boxes or {}) do
          for slot = 1, S.IN_BOX_COUNT do
            local mon = bx.mons[slot]
            if mon then S.fullHealMon(mon, session()); mon.status = nil end
          end
        end
      end)
    end
    return closeBox(...)
  end

  -- OPEN FROM: a BOXES row on the START menu, unless the
  -- choice is PC only (the cart's PC is always there either way)
  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items)
    if option("access", "both") == "pc" or type(items) ~= "table" then return items end
    -- link, Union Room, Safari, Frontier and tutorial menus: the cart allows no PC there
    local okKind, kind = pcall(function() return require("src.ui.game3.start_menu")._kind end)
    if okKind and kind ~= nil and kind ~= "normal" then return items end
    -- after POKeMON when the menu has it, else just above EXIT (the last row)
    local at = math.max(0, #items - 1)
    for i, e in ipairs(items) do if e.id == "pokemon" or e.id == "POKEMON" then at = i end end
    table.insert(items, math.min(at + 1, #items + 1), {
      id = "gen3_box", label = "BOXES",
      onSelect = function()
        pcall(function() require("src.ui.game3.start_menu").close(true) end)
        local s = game and game.session or require("src.core.game3.runtime").getSession()
        BoxStorageUI.show({ session = s })
      end,
    })
    return items
  end)

  mod.hooks:wrap("input.wheel", function(next, game, dy)
    if not touchOn() then return next(game, dy) end
    if not (BoxStorageUI.open and type(dy) == "number" and dy ~= 0) then return next(game, dy) end
    if pc.view then zoom(dy > 0 and 1 or -1)
    elseif active() then press(dy > 0 and "up" or "down")
    elseif BoxStorageUI.mode == "browse" then press(dy > 0 and "l" or "r") end
    return true
  end)
end
