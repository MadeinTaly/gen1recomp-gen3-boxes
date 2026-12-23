return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local Window = require("src.ui.game3.window")
  local pc = lib("gen3/state")
  local option = lib("gen3/options").option
  local se = lib("gen3/sound").se

  -- ------- WHAT'S NEW, Gen 3's own
  --
  -- Separate version and "seen" key from the Gen 1/2 panel. Bump NEWS3_VERSION
  -- when a page here changes, not on every release.
  local NEWS3_VERSION = "1.28.0"
  local NEWS3 = {
    { title = "IV AND EV", lines = {
      "The POKéMON under the cursor",
      "shows its IVs and EVs: by its",
      "data in ALL BOXES, over its",
      "picture on the small screen.",
      "It is on; SHOW IV/EV in the",
      "OPTIONS turns it off." } },
    { title = "BOX TOOLS", lines = {
      "Three tools that are off:",
      "MOVE MANY, PARTY PRESETS and",
      "LIVING DEX. Turn them on in",
      "START > MODS > Gen 3 Box >",
      "OPTIONS, then open a box's",
      "menu: BOX TOOLS." } },
    { title = "MOVE MANY", lines = {
      "In ALL BOXES, A or a tap",
      "ticks POKéMON in any box.",
      "START, or a tap on a box's",
      "name, moves them all there.",
      "B ends it." } },
    { title = "PRESETS AND LIVING DEX", lines = {
      "PARTY PRESETS keeps six",
      "parties to call back.",
      "LIVING DEX puts every box in",
      "National order and leaves the",
      "missing ones empty. It asks",
      "first, and has UNDO." } },
    { title = "ALL BOXES", lines = {
      "The PC opens on every box",
      "at once (FULL SCREEN).",
      "Drag a POKéMON, or tap it,",
      "to move it. START shows the",
      "party; a box's name opens its",
      "menu. Wheel or pinch zooms." } },
    { title = "SKIN AND POINTER", lines = {
      "A on the box name opens",
      "the box menu: SKIN and",
      "POINTER change the look,",
      "shown live as you scroll.",
      "B puts back what was there." } },
    { title = "WALLPAPER PREVIEW", lines = {
      "Scrolling the themes and",
      "wallpapers puts each one on",
      "the box as you go. A keeps",
      "it, B puts the old one back." } },
    { title = "WALLPAPERS", lines = {
      "WALLPAPER picks a theme",
      "first. After the game's own:",
      "NATURE, FOOD, ADVENTURE",
      "and RETRO, eighteen new",
      "wallpapers in all." } },
    { title = "TOUCH", lines = {
      "Tap a POKéMON, a button or",
      "a menu row: it is A there.",
      "Drag to scroll: boxes, pages",
      "of ALL BOXES, SKIN, POINTER",
      "and wallpaper lists." } },
    { title = "OPTIONS", lines = {
      "START > MODS > Gen 3 Box >",
      "OPTIONS turns any of this",
      "off, and picks the skin,",
      "pointer and shadow." } },
  }

  function pc.openNews() pc.newsPage = 1; se("SE_SELECT") end
  local function closeNews()
    pc.newsPage = nil
    pcall(function() mod.save:set("newsSeen3", NEWS3_VERSION) end)
    se("SE_SELECT")
  end

  local show = BoxStorageUI.show
  BoxStorageUI.show = function(...)
    local r = show(...)
    -- FULL SCREEN: ALL BOXES is the screen, once WHAT'S NEW (if any) is read;
    -- MOVE ITEMS (FireRed/LeafGreen) is an item screen and stays the cart's
    if option("fullscreen", true) ~= false and BoxStorageUI.subMode ~= "move_items" then
      pc.autoView = true
    end
    local ok, seen = pcall(function() return mod.save:get("newsSeen3") end)
    if not (ok and seen == NEWS3_VERSION) then pc.newsPage = 1 end
    return r
  end

  local inputBelow = BoxStorageUI.handleInput
  BoxStorageUI.handleInput = function(input)
    if not (pc.newsPage and BoxStorageUI.open) then return inputBelow(input) end
    if input:wasPressed("b") then closeNews()
    elseif input:wasPressed("a") or input:wasPressed("right") then
      if pc.newsPage >= #NEWS3 then closeNews() else pc.newsPage = pc.newsPage + 1; se("SE_SELECT") end
    elseif input:wasPressed("left") and pc.newsPage > 1 then pc.newsPage = pc.newsPage - 1; se("SE_SELECT") end
  end

  local drawBelow = BoxStorageUI.draw
  BoxStorageUI.draw = function(...)
    pc.resumeView()
    drawBelow(...)
    if not (pc.newsPage and BoxStorageUI.open) then return end
    local page = NEWS3[pc.newsPage]
    -- the cart's own window, most of the 240x160 frame
    Window.stdFrame(Window.template(2, 2, 26, 16))
    Window.printPx(string.format("WHAT'S NEW %s  %d/%d", NEWS3_VERSION, pc.newsPage, #NEWS3), 24, 20, { small = true })
    Window.printPx(page.title, 24, 34)
    for i, line in ipairs(page.lines) do
      Window.printPx(line, 24, 34 + i * 14, { small = true })
    end
    Window.printPx(pc.newsPage < #NEWS3 and "A: NEXT   B: CLOSE" or "A / B: CLOSE", 24, 136, { small = true })
  end
end
