-- COMPARE: two Pokemon side by side. It only reads.
return function(mod, lib)
  local Font = require("src.render.Font")
  local Strings = require("src.core.Strings")
  local isGen2 = lib("gen12/settings").isGen2
  local storage = lib("gen12/storage")
  local defOf, nameOf = storage.defOf, storage.nameOf

  local STATS = { { "HP", "hp" }, { "ATK", "attack" }, { "DEF", "defense" }, { "SPD", "speed" } }
  local SPECIALS = { { { "SPC", "special" } }, { { "SP.A", "specialAttack" }, { "SP.D", "specialDefense" } } }

  return function(game, self, parts)
    local index, list, say = parts.index, parts.list, parts.say

    -- A boxed Pokemon may carry no stat block. The engine's own formula fills
    -- one on a copy, so looking writes nothing in the save.
    local function statsOf(mon)
      local copy = {}
      for key, value in pairs(mon) do copy[key] = value end
      parts.ensureStats(copy)
      return type(copy.stats) == "table" and copy.stats or {}
    end

    -- { left, label, right } lines
    local function rows(a, b)
      local function each(label, read)
        local left = not a.isEgg and read(a)
        local right = not b.isEgg and read(b)
        return { tostring(left or "--"), label, tostring(right or "--") }
      end
      local function typeAt(i)
        return function(mon)
          local types = (defOf(game, mon) or {}).types or {}
          if types[i] ~= types[i - 1] then return types[i] end
        end
      end
      local out = { { nameOf(game, a), "", nameOf(game, b) },
                    each("LV", function(mon) return mon.level end),
                    each("", typeAt(1)), each("", typeAt(2)) }
      local stats = { [a] = statsOf(a), [b] = statsOf(b) }
      for _, group in ipairs({ STATS, SPECIALS[isGen2(game) and 2 or 1] }) do
        for _, stat in ipairs(group) do
          out[#out + 1] = each(stat[1], function(mon) return stats[mon][stat[2]] end)
        end
      end
      return out
    end
    self.compareRows = rows

    function parts.startCompare()
      self.compare = {}
      self.markMode, self.moveMany = false, false
      say(Strings("A: PICK THE FIRST"))
    end

    function parts.pickCompared()
      local mon = list()[index()]
      if not mon then return end
      local picked = self.compare
      if picked[1] == mon then return say(Strings("PICK ANOTHER ONE.")) end
      picked[#picked + 1] = mon
      if #picked == 1 then say(Strings("%s AND...?", nameOf(game, mon))) end
    end

    function parts.comparing() return self.compare ~= nil and self.compare[2] ~= nil end

    function parts.updateCompare()
      local input = game.input
      if input:wasPressed("a") or input:wasPressed("b") then self.compare = nil end
    end

    function parts.drawCompare()
      parts.drawPage(function(left, y, step, inner, bottom)
        -- half the page each, less a glyph between them
        local half = math.floor((inner - 8) / 2)
        for i, row in ipairs(rows(self.compare[1], self.compare[2])) do
          -- names and types want the half; numbers leave the middle to the label
          local a, b = parts.fitTo(row[1], half), parts.fitTo(row[3], half)
          Font.draw(a, left, y)
          Font.draw(b, left + (inner - Font.width(b)) * step, y)
          Font.draw(row[2], left + math.floor((inner - Font.width(row[2])) / 2) * step, y)
          y = y + (i == 1 and 14 or 10) * step
        end
        Font.draw(Strings("A:CLOSE"), left, bottom - 12 * step)
      end)
    end
  end
end
