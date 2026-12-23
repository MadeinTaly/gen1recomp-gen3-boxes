-- The options of a Gen 1 or Gen 2 boot, and which of the two is running
return function(mod)
  -- Asked fresh on every call: a save carries `generation` once it exists; the
  -- fallback is pcall'd because the test harness runs without a booted game.
  local function isGen2(game)
    local save = game and game.save
    if save and save.generation ~= nil then
      return save.generation == 2
    end
    local ok, generation = pcall(function()
      return require("src.core.GameVersion").generation()
    end)
    return ok and generation == 2
  end

  -- `gen1Only` rows are left out of the menu on a Gold boot.
  local schema = {
    { key = "access", label = "OPEN FROM", type = "choice", default = "both",
      choices = {
        { "START+PC", "both" },
        { "START", "start" },
        { "PC", "pc" },
      } },
    { key = "wrap", label = "CURSOR WRAP", type = "toggle", default = true },
    -- Off by default: free healing is an economy change.
    { key = "heal", label = "BOX HEALS", type = "toggle", default = false },
    { key = "grid", label = "GRID", type = "choice", default = "classic",
      gen1Only = true,
      choices = {
        { "CLASSIC", "classic" },
        { "BIG", "big" },
      } },
    -- As many 5x4 panels as fit, each with its own name and wallpaper. GRID
    -- still picks the size of a cell.
    { key = "fullscreen", label = "FULL SCREEN", type = "toggle",
      default = true },
    -- Off leaves the buttons-only screen exactly. Two fingers drive GRID.
    { key = "touch", label = "TOUCH", type = "toggle", default = true },
    -- ONE animates only the Pokemon under the cursor.
    { key = "anim", label = "ANIMATE", type = "choice", default = "all",
      choices = {
        { "ALL", "all" },
        { "ONE", "one" },
        { "OFF", "off" },
      } },
    -- The neighbouring boxes, sliced by the screen edge.
    { key = "peek", label = "PEEK NEXT BOX", type = "toggle", default = true },
    { key = "placeCry", label = "PLACE CRY", type = "toggle", default = true },
    -- Does nothing unless Wilds of Kanto is installed.
    { key = "owSprites", label = "OW SPRITES", type = "toggle", default = true },
    -- Off pins every wallpaper at phase zero.
    { key = "animate", label = "ANIMATE", type = "toggle", default = true },
    -- What the BOX MENU carries beyond the essentials: off, the row is not there.
    -- MOVE MANY was always there, so it stays on; PARTY PRESETS is new and moves Pokemon.
    { key = "duplicates", label = "FIND DUPLICATES", type = "toggle", default = true },
    { key = "boxInfo", label = "BOX INFO", type = "toggle", default = true },
    { key = "compare", label = "COMPARE", type = "toggle", default = true },
    { key = "moveMany", label = "MOVE MANY", type = "toggle", default = true },
    { key = "presets", label = "PARTY PRESETS", type = "toggle", default = false },
    -- How opaque each slot is over the wallpaper.
    { key = "slots", label = "SLOTS", type = "choice", default = "15",
      choices = {
        { "CLEAR", "0" },
        { "10%", "10" },
        { "15%", "15" },
        { "25%", "25" },
        { "40%", "40" },
        { "60%", "60" },
        { "80%", "80" },
      } },
    -- How opaque the header and footer bands are. Zero is honoured if a save
    -- carries it, but not offered.
    { key = "bands", label = "BANDS", type = "choice", default = "SOLID",
      choices = {
        { "SOLID", "SOLID" },
        { "60%", "60" },
        { "30%", "30" },
        { "15%", "15" },
      } },
  }

  -- Published twice: at load only the ROM version can be asked, and game.ready
  -- settles it with a game in hand. define() never touches stored values.
  local function publishOptions(game)
    local rows = {}
    for _, row in ipairs(schema) do
      if not (row.gen1Only and isGen2(game)) then rows[#rows + 1] = row end
    end
    mod.options:define(rows)
  end

  publishOptions(nil)
  mod.events:on("game.ready", function(payload)
    publishOptions(payload and payload.game)
  end)

  -- Every reader falls back rather than trusting the stored value: an engine
  -- that cannot answer must not take a frame down.
  local function option(key, default)
    local ok, value = pcall(function() return mod.options:get(key) end)
    if ok and value ~= nil then return value end
    return default
  end

  -- The save first, the option second: `mod.options` has no setter, so a pinch
  -- lands in `mod.save` and the option is what a fresh save starts from.
  local function gridChoice()
    local ok, saved = pcall(function() return mod.save:get("grid") end)
    if ok and (saved == "big" or saved == "classic") then return saved end
    return option("grid", "classic")
  end

  -- true when the choice changed
  local function setGridChoice(value)
    if value ~= "big" and value ~= "classic" then return false end
    if gridChoice() == value then return false end
    local ok = pcall(function() mod.save:set("grid", value) end)
    return ok and gridChoice() == value
  end

  -- The slot opacity, 0..1. An unreadable value falls to the default rather
  -- than to invisible.
  local function slotAlpha()
    local n = tonumber(option("slots")) or 15
    return math.max(0, math.min(100, n)) / 100
  end

  -- The opacity of the header and footer bands, 0..1, or nil for SOLID. Nil is
  -- not 1: solid bands need no caption ink.
  local function bandAlpha()
    local n = tonumber(option("bands"))
    return n and math.max(0, math.min(100, n)) / 100 or nil
  end

  local function opensFrom(menu)
    local access = option("access", "both")
    return access == "both" or access == menu
  end

  return {
    isGen2 = isGen2,
    gridChoice = gridChoice,
    setGridChoice = setGridChoice,
    slotAlpha = slotAlpha,
    bandAlpha = bandAlpha,
    onStart = function() return opensFrom("start") end,
    onPC = function() return opensFrom("pc") end,
    fullOn = function() return option("fullscreen") == true end,
    touchOn = function() return option("touch") == true end,
    peekOn = function() return option("peek") == true end,
    wrapOn = function() return option("wrap") == true end,
    healing = function() return option("heal") == true end,
    placeCryOn = function() return option("placeCry") ~= false end,
    animateOn = function() return option("animate") ~= false end,
    owSpritesOn = function() return option("owSprites") == true end,
    duplicatesOn = function() return option("duplicates") == true end,
    boxInfoOn = function() return option("boxInfo") == true end,
    compareOn = function() return option("compare") == true end,
    moveManyOn = function() return option("moveMany") == true end,
    presetsOn = function() return option("presets") == true end,
    animMode = function() return option("anim", "all") end,
  }
end
