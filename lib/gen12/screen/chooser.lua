-- The WALLPAPER chooser. It is drawn by this screen rather than pushed as a
-- menu and has no window, so the box itself is the preview: the footer says the
-- scene and the artist. Up and down change the scene, left and right the artist.
return function(mod, lib)
  local Strings = require("src.core.Strings")
  local papers = lib("gen12/papers")
  local wallpapers = lib("gen12/wallpapers")
  local WALLPAPERS, artFor = wallpapers.WALLPAPERS, wallpapers.artFor

  return function(game, self, parts)
    local say = parts.say

    local function openChooser(parent)
      local n = game.save.currentBox
      local current = papers.paperEntry(n)
      local scene = 1
      for i, w in ipairs(WALLPAPERS) do
        if w.id == current.id then scene = i end
      end
      local id = WALLPAPERS[scene].id
      -- `artBy` remembers the artist per scene, so moving up and down keeps the
      -- one picked
      local artBy = { [current.id] = current.art }
      self.paperPick = { cat = scene, id = id, art = artBy[id] or 1, artBy = artBy, box = n }
      self.header = false
      parent:close()
    end

    local function toScene(pick, i)
      pick.cat, pick.id = i, WALLPAPERS[i].id
      pick.art = pick.artBy[pick.id] or 1
    end

    local function toArtist(pick, i)
      pick.art, pick.artBy[pick.id] = i, i
    end

    -- SELECT marks a favourite for the mod, not for this box.
    local function markFavourite(pick)
      if pick.id == "FAVE" then
        say(Strings("PICK A REAL ONE."))
      else
        local added = papers.toggleFave(pick.id, pick.art)
        say(Strings(added and "ADDED TO FAVOURITES." or "REMOVED."))
      end
    end

    local function updateChooser()
      local input = game.input
      local pick = self.paperPick
      if input:wasPressed("up") or input:wasPressed("down") then
        local step = input:wasPressed("up") and -1 or 1
        pick.moved = true
        toScene(pick, ((pick.cat - 1 + step) % #WALLPAPERS) + 1)
      elseif input:wasPressed("left") or input:wasPressed("right") then
        local step = input:wasPressed("left") and -1 or 1
        pick.moved = true
        toArtist(pick, ((pick.art - 1 + step) % #artFor(pick.id)) + 1)
      elseif input:wasPressed("select") then
        markFavourite(pick)
      elseif input:wasPressed("start") then
        -- RANDOM draws the scene and the artist together
        pick.moved = true
        toScene(pick, math.random(#WALLPAPERS))
        toArtist(pick, math.random(#artFor(pick.id)))
      elseif input:wasPressed("a") then
        papers.setPaperEntry(pick.box, pick.id, pick.art)
        self.paperPick = nil
        say(Strings("WALLPAPER SET."))
      elseif input:wasPressed("b") then
        self.paperPick = nil
      end
    end

    -- The footer's two halves while the chooser is open.
    local function chooserLine()
      local pick = self.paperPick
      if not pick then return nil end
      -- Until the first move the footer says which keys work.
      if not pick.moved then
        return Strings("UP/DOWN SCENE"), Strings("L/R ARTIST")
      end
      local styles = artFor(pick.id)
      local by = (styles[math.max(1, math.min(#styles, pick.art))] or styles[1]).by
      if #styles > 1 then by = "<" .. by .. ">" end
      -- the font has no star, so the mark is a word
      if papers.faveIndexOf(pick.id, pick.art) then by = by .. " FAV" end
      return pick.id, by
    end

    parts.openChooser = openChooser
    parts.updateChooser = updateChooser
    parts.chooserLine = chooserLine
  end
end
