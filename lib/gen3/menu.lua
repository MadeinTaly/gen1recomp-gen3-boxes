-- The lists that replace the cart's box menu and wallpaper picker
return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local PcChrome = require("src.ui.game3.pc_chrome")
  local Presentation = require("src.ui.game3.storage_presentation")
  local Profile = require("src.core.game3.profile")
  local RomText = require("src.core.game3.rom_text")
  local RsStorage = require("src.ui.game3.rs.storage_policy")
  local Window = require("src.ui.game3.window")
  local pc = lib("gen3/state")
  local catalog = lib("gen3/catalog")
  local FIRST_ID, POINTERS = catalog.FIRST_ID, catalog.POINTERS
  local SKINS, THEMES = catalog.SKINS, catalog.THEMES
  local WALLPAPERS = catalog.WALLPAPERS
  local options = lib("gen3/options")
  local choose, chosen, find = options.choose, options.chosen, options.find
  local option = options.option
  local se = lib("gen3/sound").se
  local chrome = lib("gen3/chrome")
  local tools = lib("gen3/tools")
  local apply, extraWallpapers = chrome.apply, chrome.extraWallpapers

  -- ------- the lists that replace the cart's box menu and wallpaper picker
  local function session() return BoxStorageUI._session end

  -- pokeemerald/src/pokemon_storage_system.c:135 and its FRLG twin, the
  -- index of "FOREST" in sMenuTexts (box_storage_ui.lua MENU_TEXT_FOREST*)
  local function forestText()
    return Profile.family(session()) == "rse" and 23 or 22
  end

  local function wallpaperName(id)
    local entry = WALLPAPERS[id - FIRST_ID + 1]
    if entry then return entry.name end
    local ok, name = pcall(function()
      if RsStorage.matches(session()) then return RsStorage.wallpaperName(id) end
      return RomText.at("sMenuTexts", forestText() + id - 1)
    end)
    return ok and name or ("WALLPAPER " .. id)
  end

  -- pokeemerald/src/pokemon_storage_system.c:4334: FRIENDS once Walda's
  -- phrase is solved, at the id right after the cart's sixteen
  local function friendsUnlocked()
    local s = session()
    local walda = type(s) == "table" and s.waldaPhrase
    return not RsStorage.matches(s) and Profile.family(s) == "rse" and type(walda) == "table"
      and walda.unlocked == true and PcChrome.hasFriends()
  end

  -- the cart's themes are sMenuTexts 18-21 (SCENERY 1, 2, 3, ETC; FRIENDS
  -- right before FOREST) and four wallpapers each, in order
  local function themeEntries()
    local out, rs = {}, RsStorage.matches(session())
    for g = 1, 4 do
      local ok, name = pcall(function()
        if rs then return RsStorage.text(({ "Scenery1", "Scenery2", "Scenery3", "Etc" })[g]) end
        return RomText.at("sMenuTexts", 17 + g)
      end)
      out[#out + 1] = { theme = g, name = ok and name or ({ "SCENERY 1", "SCENERY 2", "SCENERY 3", "ETC" })[g],
                        ids = { (g - 1) * 4 + 1, (g - 1) * 4 + 2, (g - 1) * 4 + 3, (g - 1) * 4 + 4 } }
    end
    if friendsUnlocked() then
      local ok, name = pcall(RomText.at, "sMenuTexts", forestText() - 1)
      out[#out + 1] = { theme = 5, name = ok and name or "FRIENDS", friends = true,
                        ids = { #PcChrome.wallpaperNames() + 1 } }
    end
    if extraWallpapers() then
      for i, t in ipairs(THEMES) do out[#out + 1] = { theme = 10 + i, name = t.name, ids = t.ids } end
    end
    return out
  end

  local function wallpaperEntries()
    local out = {}
    for _, id in ipairs(pc.theme and pc.theme.ids or {}) do out[#out + 1] = { id = id, name = wallpaperName(id) } end
    return out
  end

  -- ------- BOX TOOLS: `list` opens another list, `run` acts and may answer
  local function on(key) return option(key, false) == true end
  local function toolEntries()
    local out = {}
    if on("moveMany") and option("fullscreen", true) ~= false then
      out[#out + 1] = { name = "MOVE MANY", run = function() pc.startMany() end }
    end
    if on("presets") then out[#out + 1] = { name = "PARTY PRESETS", list = "presets" } end
    if on("livingDex") then
      out[#out + 1] = { name = "LIVING DEX", list = "living" }
      if tools.canUndo(session()) then
        out[#out + 1] = { name = "UNDO LIVING DEX", run = function() return tools.undoLiving(session()) end }
      end
    end
    return out
  end
  local TOOL_LISTS = {
    tools = toolEntries,
    presets = function()
      local out = {}
      for slot = 1, tools.presets.SLOTS do
        local preset = tools.presets.get(slot)
        out[slot] = { slot = slot, name = slot .. " " .. (preset and preset.name or "SAVE PARTY") }
        if preset then out[slot].list = "preset"
        else out[slot].run = function() return tools.savePreset(session(), slot) end end
      end
      return out
    end,
    preset = function()
      local slot = pc.preset
      return { { name = "RECALL", run = function() return tools.recall(session(), slot) end },
               { name = "SAVE OVER IT", run = function() return tools.savePreset(session(), slot) end },
               { name = "DELETE", run = function() tools.presets.keep(slot, nil); return "DELETED." end } }
    end,
    -- NO first: it moves everything
    living = function()
      return { { name = "NO", run = function() end },
               { name = "YES", run = function() return tools.livingDex(session()) end } }
    end,
    message = function() return { { name = "OK", run = function() end } } end,
  }
  local TOOL_TITLES = { tools = "Box tools.", presets = "Party presets.", preset = "This preset.",
                        living = "Reorder every box?" }
  local TOOL_PARENT = { tools = "menu", presets = "tools", preset = "presets", living = "tools" }

  -- the cart's box menu rows (box_storage_ui.lua box_actions / menu_text),
  -- with ours before CANCEL
  local MENU_TEXT = { CANCEL = 0, ["SWITCH BOX"] = 9, WALLPAPER = 10 }
  local function boxMenuEntries()
    local rs = RsStorage.matches(session())
    local acts = rs and RsStorage.boxActions() or { "SWITCH BOX", "WALLPAPER", "CANCEL" }
    local out = {}
    for i, act in ipairs(acts) do
      if act == "CANCEL" then
        if option("fullscreen", true) ~= false then out[#out + 1] = { ours = "all", name = "ALL BOXES" } end
        if #toolEntries() > 0 then out[#out + 1] = { ours = "tools", name = "BOX TOOLS" } end
        out[#out + 1] = { ours = "news", name = "WHAT'S NEW" }
        out[#out + 1] = { ours = "skin", name = "SKIN" }
        out[#out + 1] = { ours = "pointer", name = "POINTER" }
      end
      local okName, name = pcall(function()
        if rs then return RsStorage.menuText(act) end
        return RomText.at("sMenuTexts", MENU_TEXT[act])
      end)
      out[#out + 1] = { native = i, name = okName and name or act }
    end
    return out
  end

  local function currentBox()
    local storage = require("src.core.game3.storage").ensure(session())
    return storage and storage.boxes[storage.currentBox or 1]
  end

  local function listFor(kind)
    if kind == "menu" then return boxMenuEntries() end
    if TOOL_LISTS[kind] then return TOOL_LISTS[kind]() end
    if kind == "theme" then return themeEntries() end
    if kind == "wallpaper" then return wallpaperEntries() end
    if kind == "skin" then return SKINS end
    return POINTERS
  end

  local function open(kind)
    pc.list, pc.cursor = kind, 1
    local entries = listFor(kind)
    if kind == "theme" then
      local box = currentBox()
      if pc.wpBefore == nil then pc.wpBefore = box and box.wallpaper end
      for i, t in ipairs(entries) do
        for _, id in ipairs(t.ids) do if box and id == box.wallpaper then pc.cursor = i end end
      end
    elseif kind == "wallpaper" then
      local box = currentBox()
      for i, e in ipairs(entries) do if box and e.id == box.wallpaper then pc.cursor = i end end
    elseif kind == "skin" or kind == "pointer" then
      local key = kind == "skin" and "gen3_skin" or "gen3_pointer"
      pc.before = chosen(key, kind == "skin" and "original" or "hand")
      local _, at = find(entries, pc.before)
      pc.cursor = at
    end
  end

  local function previewWallpaper()
    local box = currentBox()
    if not box then return end
    local entries = listFor(pc.list)
    local e = entries[pc.cursor]
    if not e then return end
    local id
    if pc.list == "theme" then
      for _, x in ipairs(e.ids) do if x == pc.wpBefore then id = x end end
      id = id or e.ids[1]
    else
      id = e.id
    end
    if id and box.wallpaper ~= id then box.wallpaper = id; pc.quiet = true end
  end

  -- live preview: what is under the cursor is on screen
  local function preview()
    if pc.list == "skin" then choose("gen3_skin", SKINS[pc.cursor].id); apply() end
    if pc.list == "pointer" then choose("gen3_pointer", POINTERS[pc.cursor].id); apply() end
    if pc.list == "theme" or pc.list == "wallpaper" then previewWallpaper() end
  end

  local function close(mode)
    pc.list, pc.cursor, pc.before, pc.wpBefore = nil, nil, nil, nil
    BoxStorageUI.mode = mode
  end

  local function active()
    if not BoxStorageUI.open then pc.list = nil; return false end
    local mode = BoxStorageUI.mode
    if mode == "box_menu" then
      if pc.list ~= "menu" and pc.list ~= "skin" and pc.list ~= "pointer"
          and not TOOL_LISTS[pc.list] then open("menu") end
      return true
    end
    if mode == "pick_wallpaper" or mode == "pick_wallpaper_group" then
      if pc.list ~= "theme" and pc.list ~= "wallpaper" then open("theme") end
      return true
    end
    pc.list = nil
    return false
  end

  local handleInput = BoxStorageUI.handleInput

  local function setWallpaper(id)
    local box = currentBox()
    if box then box.wallpaper = id end
  end

  -- A on the box menu
  local function runMenuRow(input, row)
    if row.native then
      -- the cart runs its own row: select it, hand it the A press
      BoxStorageUI.boxMenuCursor = row.native
      pc.list = nil
      handleInput(input)
    elseif row.ours == "news" then
      close("browse"); pc.openNews()
    elseif row.ours == "all" then
      close("browse"); pc.openView()
    else
      open(row.ours); se("SE_SELECT")
    end
  end

  -- A on any other list
  local function pickRow(row)
    if row.list then
      pc.preset = row.slot
      open(row.list); se("SE_SELECT")
      return
    elseif row.run then
      if pc.list == "message" or not BoxStorageUI.holdingMon then pc.message = row.run()
      else pc.message = "PUT IT DOWN FIRST." end
      -- storage may have changed under the cart's screen: nothing for it to animate
      if pc.message then open("message"); pc.quiet = true elseif pc.list then close("browse") end
      se("SE_SELECT")
      return
    end
    if pc.list == "theme" and not row.friends then
      pc.theme = row
      local keep = pc.wpBefore
      open("wallpaper"); pc.wpBefore = keep
      preview(); se("SE_SELECT")
      return
    end
    -- FRIENDS is one wallpaper: the cart sets it straight away
    if pc.list == "theme" then setWallpaper(row.ids[1]) end
    if pc.list == "wallpaper" then setWallpaper(row.id) end
    close("browse"); se("SE_BAG_POCKET")
  end

  -- B: one list back, undoing the preview
  local function backOut()
    if TOOL_PARENT[pc.list] then
      open(TOOL_PARENT[pc.list]); se("SE_SELECT")
      return
    end
    if pc.list == "skin" or pc.list == "pointer" then
      local from = pc.list
      choose(from == "skin" and "gen3_skin" or "gen3_pointer", pc.before); apply()
      open("menu")
      for i, e in ipairs(listFor("menu")) do if e.ours == from then pc.cursor = i end end
    elseif pc.list == "wallpaper" then
      -- back to the themes, on the one we came from
      local from = pc.theme
      open("theme")
      for i, t in ipairs(listFor("theme")) do if from and t.theme == from.theme then pc.cursor = i end end
    else
      local box = pc.list == "theme" and pc.wpBefore ~= nil and currentBox()
      if box and box.wallpaper ~= pc.wpBefore then box.wallpaper = pc.wpBefore; pc.quiet = true end
      close("browse")
    end
    se("SE_SELECT")
  end

  BoxStorageUI.handleInput = function(input)
    if pc.view then return pc.viewInput(input) end
    if not active() then return handleInput(input) end
    local p = BoxStorageUI._presentation
    if p and p:busy() then return end
    local snapshot = p and Presentation.capture(BoxStorageUI)
    local entries = listFor(pc.list)
    pc.cursor = math.max(1, math.min(pc.cursor or 1, #entries))
    if input:wasPressed("up") then
      pc.cursor = (pc.cursor - 2) % #entries + 1; se("SE_SELECT"); preview()
    elseif input:wasPressed("down") then
      pc.cursor = pc.cursor % #entries + 1; se("SE_SELECT"); preview()
    elseif input:wasPressed("a") then
      local row = entries[pc.cursor]
      if pc.list == "menu" then
        runMenuRow(input, row)
        -- the cart animates its own row
        if row.native then return end
      else
        pickRow(row)
      end
    elseif input:wasPressed("b") then
      backOut()
    end
    -- a preview swaps the wallpaper outright: no fade on every step
    if p and BoxStorageUI.open and not pc.quiet then p:observe(snapshot, Presentation.capture(BoxStorageUI)) end
    pc.quiet = nil
  end

  -- Ruby and Sapphire's NAME row and BOX TOOLS make nine: closer, to stay on screen
  local function menuPitch(rows) return rows > 8 and 14 or 16 end

  -- the list window, in the cart's 240x160: drawn on the cart's screen, and
  -- over ALL BOXES when the menu was opened from there
  local function drawPopup()
    local entries = listFor(pc.list)
    local at = math.max(1, math.min(pc.cursor or 1, #entries))
    if pc.list == "menu" then
      -- box_storage_ui.lua "10. Box Menu Popup"
      local pitch = menuPitch(#entries)
      Window.stdFrame(Window.template(5, 3, 12, math.ceil(#entries * pitch / 8)))
      for i, e in ipairs(entries) do
        local y = 26 + (i - 1) * pitch
        if i == at then Window.cursorPx(42, y) end
        Window.printPx(e.name, 50, y)
      end
      return
    end
    -- box_storage_ui.lua "11. Wallpaper Picker Popup":
    -- pokefirered/src/pokemon_storage_system_tasks.c:279
    Window.stdFrame(Window.template(5, 2, 14, 10))
    local title
    if TOOL_LISTS[pc.list] then
      title = TOOL_TITLES[pc.list] or pc.message
    elseif pc.list == "theme" then
      local ok, t = pcall(function()
        return RsStorage.matches(session()) and RsStorage.text("PickATheme") or RomText.plain("gText_PickTheme")
      end)
      title = ok and t or "Pick a theme."
    elseif pc.list == "wallpaper" then
      title = RsStorage.matches(session()) and RsStorage.text("PickAWallpaper")
        or RomText.plain("gText_PickTheWallpaper")
    else
      title = pc.list == "skin" and "Pick a skin." or "Pick a pointer."
    end
    Window.printPx(title, 44, 18, { small = true })
    for i = 1, math.min(4, #entries) do
      local e = entries[(at - 1 + i - 1) % #entries + 1]
      local y = 34 + (i - 1) * 14
      if i == 1 then Window.cursorPx(44, y) end
      Window.printPx(e.name, 52, y)
    end
  end

  local draw = BoxStorageUI.draw
  BoxStorageUI.draw = function(...)
    if not active() then return draw(...) end
    -- the box underneath, without the cart's popup
    local mode = BoxStorageUI.mode
    BoxStorageUI.mode = "browse"
    local ok, err = pcall(draw, ...)
    BoxStorageUI.mode = mode
    if not ok then error(err, 0) end
    drawPopup()
  end

  return {
    session = session,
    active = active,
    drawPopup = drawPopup,
    listFor = listFor,
    preview = preview,
    menuPitch = menuPitch,
    close = close,
  }
end
