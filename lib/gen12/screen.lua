-- The box screen of Gen 1 and Gold: its state, and the parts that act on it
local PARTS = { "surface", "exit", "captions", "grid", "carry", "search", "marking", "zones",
                "overworld", "pics", "news", "compare", "chooser", "presets", "menus", "input", "draw" }

return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Strings = require("src.core.Strings")

  -- In this order: a part takes from `parts` what the ones before it left.
  local loaded = {}
  for i, name in ipairs(PARTS) do loaded[i] = lib("gen12/screen/" .. name) end

  return function(game, newsVersion)
    Boxes.ensure(game.save)

    local self = {
      game = game,
      isOpaque = true,   -- a full-screen replacement: nothing under it draws
      mode = "box",      -- "box" | "party"
      col = 0, row = 0,  -- zero-based, so the modulo wrap is honest
      header = false,    -- the cursor is on the box title; "box" mode only
      held = nil,        -- { mon = ..., from = "box"|"party" }
      notice = nil,
      noticeAt = 0,
      -- SORT's one-deep undo, kept while this screen is open
      sortUndo = nil,    -- { boxNum = ..., mons = { ... } }
      -- FIND's last query, re-run by FIND NEXT
      findQuery = nil,   -- { kind = "species"|"type"|"mark"|"duplicate", value = ... }
      -- MARK MODE: A opens the marking window, B leaves the mode
      markMode = false,
      markWindow = nil,  -- { mon = ..., cursor = 1 } while the window is open
      -- COMPARE: the Pokemon picked, two when the page is open
      compare = nil,     -- { first, second }
      -- MOVE MANY: the ticked slots, and the one box they belong to
      manyBox = nil,
      many = {},
      -- Wilds of Kanto's sprite per mon, or `false` for a miss. Weak keys, so a
      -- released Pokemon is not kept alive by its cache row.
      owSpriteCache = setmetatable({}, { __mode = "k" }),
      newsVersion = newsVersion,
    }

    local parts = {}
    for _, part in ipairs(loaded) do part(game, self, parts) end

    -- in FULL SCREEN the cursor starts on the current box's panel
    parts.focusBox(game.save.currentBox)
    parts.say(Strings("UP: BOX MENU"))
    return self
  end
end
