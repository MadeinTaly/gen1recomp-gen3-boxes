-- The BOX MENU and what opens from it
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Screens = require("src.ui.Screens")
  local Strings = require("src.core.Strings")
  local settings = lib("gen12/settings")
  local isGen2 = settings.isGen2
  local boxName = lib("gen12/storage").boxName
  local MARK_ORDER = lib("gen12/marks").MARK_ORDER

  -- modkit's MK409 flags this pair as a hardcoded Gen 1 screen id: a false
  -- positive, isGen2(game) picks between them.
  local SCREEN_SUMMARY_GEN1 = "SummaryMenu"
  local SCREEN_SUMMARY_GEN2 = "Gen2SummaryMenu"

  return function(game, self, parts)
    local findNext, focusBox = parts.findNext, parts.focusBox
    local index, list = parts.index, parts.list
    local openChooser, openNews = parts.openChooser, parts.openNews
    local runFind = parts.runFind
    local say, snapshotForUndo = parts.say, parts.snapshotForUndo
    local sortBox, undoSort = parts.sortBox, parts.undoSort

    -- Gen 1's SummaryMenu pops itself; Gold's only calls onClose, and without
    -- one it stays on the stack forever (issue #5).
    local function showStats()
      local mon = self.held and self.held.mon or list()[index()]
      if not mon then return end
      if isGen2(game) then
        -- An engine build without the screen registered: do nothing.
        if not pcall(Screens.get, game, SCREEN_SUMMARY_GEN2) then return end
        Screens.push(game, SCREEN_SUMMARY_GEN2, {
          mon = mon,
          onClose = function() game.stack:pop() end,
        })
      else
        Screens.push(game, SCREEN_SUMMARY_GEN1, mon)
      end
    end

    -- from the data, so a mod's own types show up too
    local function allTypes()
      local seen, out = {}, {}
      for _, def in pairs(game.data.pokemon or {}) do
        if def.types then
          for _, t in ipairs(def.types) do
            if not seen[t] then
              seen[t] = true
              out[#out + 1] = t
            end
          end
        end
      end
      table.sort(out)
      return out
    end

    -- Pushes a list; onChoose gets the item and the list itself.
    local function pushList(kind, title, items, onChoose)
      local menu
      menu = mod.ui.ListMenu.new(game, title, items, {
        kind = "gen3_box_" .. kind,
        onChoose = function(item) onChoose(item, menu) end,
      })
      game.stack:push(menu)
    end

    -- After a choice that acted: back to the grid.
    local function closeAll(...)
      self.header = false
      for _, menu in ipairs({ ... }) do menu:close() end
    end

    local function openFindType(findMenu, boxMenu)
      local items = {}
      for i, t in ipairs(allTypes()) do items[i] = { label = t, value = t } end
      pushList("find_type", Strings("TYPE"), items, function(item, menu)
        runFind({ kind = "type", value = item.value }, { menu, findMenu, boxMenu })
      end)
    end

    local function openFindMark(findMenu, boxMenu)
      local items = {}
      for i, name in ipairs(MARK_ORDER) do items[i] = { label = Strings(name), value = name } end
      pushList("find_mark", Strings("MARK"), items, function(item, menu)
        runFind({ kind = "mark", value = item.value }, { menu, findMenu, boxMenu })
      end)
    end

    -- An empty confirm is NamingScreen's "declined" and starts no search.
    local function openFindSpecies(findMenu, boxMenu)
      game.stack:push(mod.ui.NamingScreen.new(game, {
        title = Strings("FIND SPECIES"),
        maxLen = 10,
        default = "",
        onDone = function(name)
          if name == "" then
            findMenu:close()
            boxMenu:close()
            return
          end
          runFind({ kind = "species", value = name }, { findMenu, boxMenu })
        end,
      }))
    end

    local function openFindMenu(boxMenu)
      local items = {
        { label = Strings("SPECIES"), value = "species" },
        { label = Strings("TYPE"), value = "type" },
        { label = Strings("MARK"), value = "mark" },
      }
      if settings.duplicatesOn() then
        items[#items + 1] = { label = Strings("DUPLICATES"), value = "duplicate" }
      end
      pushList("find", Strings("FIND"), items, function(item, menu)
        if item.value == "duplicate" then
          runFind({ kind = "duplicate" }, { menu, boxMenu })
          return
        end
        local open = { species = openFindSpecies, type = openFindType, mark = openFindMark }
        open[item.value](menu, boxMenu)
      end)
    end

    local function openSortMenu(boxMenu)
      pushList("sort", Strings("SORT"), {
        { label = Strings("BY DEX"), value = "dex" },
        { label = Strings("BY LEVEL"), value = "level" },
        { label = Strings("BY NAME"), value = "name" },
        { label = Strings("BY TYPE"), value = "type" },
        { label = Strings("UNDO"), value = "undo" },
      }, function(item, menu)
        if item.value ~= "undo" then
          snapshotForUndo()
          sortBox(item.value)
          say(Strings("SORTED."))
        elseif undoSort() then
          say(Strings("UNDONE."))
        else
          -- refuses, changing nothing, and stays open
          menu.footer = Strings("CAN'T UNDO NOW.")
          return
        end
        closeAll(menu, boxMenu)
      end)
    end

    local function openJumpMenu(boxMenu)
      local boxes = Boxes.ensure(game.save)
      local items = {}
      for i = 1, Boxes.COUNT do
        items[i] = {
          label = (i == game.save.currentBox and "*" or "") .. boxName(i),
          right = ("%d/%d"):format(#boxes[i], Boxes.CAPACITY),
          value = i,
        }
      end
      pushList("jump", Strings("JUMP TO BOX"), items, function(item, menu)
        focusBox(item.value)
        closeAll(menu, boxMenu)
      end)
    end

    -- An empty confirm hands back `default`, the current name. Typing the plain
    -- "BOX n" clears a custom one.
    local function renameBox(n, name)
      local names = mod.save:get("boxNames")
      if name == "" or name == Strings("BOX %d", n) then name = nil end
      if not names then
        if not name then return end
        names = {}
        mod.save:set("boxNames", names)
      end
      names[n], names[tostring(n)] = name, nil
    end

    local function openNameBoxScreen(boxMenu)
      local n = game.save.currentBox
      game.stack:push(mod.ui.NamingScreen.new(game, {
        title = Strings("BOX NAME?"),
        maxLen = 8,
        default = boxName(n),
        onDone = function(name)
          renameBox(n, name)
          closeAll(boxMenu)
        end,
      }))
    end

    -- An egg fills a slot and is nothing else here: its level is the hatchling's.
    local function openBoxInfo(boxMenu)
      local boxes = Boxes.ensure(game.save)
      local set, total = boxes[game.save.currentBox], 0
      for i = 1, Boxes.COUNT do total = total + #boxes[i] end
      local species, kinds, levels = {}, 0, {}
      for _, mon in ipairs(set) do
        if not mon.isEgg then
          levels[#levels + 1] = mon.level or 0
          if not species[mon.species] then species[mon.species], kinds = true, kinds + 1 end
        end
      end
      local low, high, sum = levels[1], levels[1], 0
      for _, level in ipairs(levels) do
        low, high, sum = math.min(low, level), math.max(high, level), sum + level
      end
      local average = #levels > 0 and math.floor(sum / #levels + 0.5) or nil
      pushList("info", boxName(game.save.currentBox), {
        { label = Strings("IN THIS BOX"), right = ("%d/%d"):format(#set, Boxes.CAPACITY) },
        { label = Strings("IN ALL"), right = ("%d/%d"):format(total, Boxes.COUNT * Boxes.CAPACITY) },
        { label = Strings("SPECIES"), right = tostring(kinds) },
        { label = Strings("LOWEST LV"), right = tostring(low or "--") },
        { label = Strings("AVERAGE LV"), right = tostring(average or "--") },
        { label = Strings("HIGHEST LV"), right = tostring(high or "--") },
      }, function(_, menu) closeAll(menu, boxMenu) end)
    end

    -- A ticks, START moves. Ticks belong to the box they were made in, because
    -- slot numbers mean nothing in another.
    local function toggleMoveMany()
      self.moveMany = not self.moveMany
      self.compare = nil
      self.many = {}
      self.manyBox = self.moveMany and game.save.currentBox or nil
      say(self.moveMany and Strings("A:TICK START:MOVE") or Strings("MOVE MANY OFF."))
    end

    -- The rows that open something are handed the box menu, to close it later.
    local OPENS = { find = openFindMenu, sort = openSortMenu, jump = openJumpMenu,
                    namebox = openNameBoxScreen, wallpaper = openChooser,
                    info = openBoxInfo, presets = parts.openPresets }
    -- The rest act and go back to the grid.
    local ACTS = {
      findnext = function() findNext(self.findQuery) end,
      markmode = function() self.markMode, self.compare = not self.markMode, nil end,
      compare = parts.startCompare,
      movemany = toggleMoveMany,
      news = openNews,
    }

    local function openBoxMenu()
      local items = { { label = Strings("FIND"), value = "find" } }
      local function row(label, value) items[#items + 1] = { label = label, value = value } end
      if self.findQuery then row(Strings("FIND NEXT"), "findnext") end
      row(Strings("SORT"), "sort")
      row(Strings("JUMP TO BOX"), "jump")
      row(Strings("NAME BOX"), "namebox")
      row(Strings("WALLPAPER"), "wallpaper")
      row(Strings("MARK MODE"), "markmode")
      if settings.moveManyOn() then row(Strings("MOVE MANY"), "movemany") end
      if settings.presetsOn() then row(Strings("PARTY PRESETS"), "presets") end
      if settings.compareOn() then row(Strings("COMPARE"), "compare") end
      if settings.boxInfoOn() then row(Strings("BOX INFO"), "info") end
      row(Strings("WHAT'S NEW"), "news")
      row(Strings("CANCEL"), "cancel")
      pushList("menu", boxName(game.save.currentBox), items, function(item, menu)
        if OPENS[item.value] then
          OPENS[item.value](menu)
        elseif ACTS[item.value] then
          ACTS[item.value]()
          closeAll(menu)
        elseif item.value == "cancel" then
          menu:close()
        end
      end)
    end

    parts.pushList = pushList
    parts.closeAll = closeAll
    parts.showStats = showStats
    parts.openBoxMenu = openBoxMenu
  end
end
