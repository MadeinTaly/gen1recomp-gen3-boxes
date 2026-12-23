-- Picking up, putting down, MOVE MANY and B
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Party = require("src.pokemon.Party")
  local Sound = require("src.core.Sound")
  local Stats = require("src.pokemon.Stats")
  local Strings = require("src.core.Strings")
  local settings = lib("gen12/settings")
  local isGen2, placeCryOn = settings.isGen2, settings.placeCryOn
  local storage = lib("gen12/storage")
  local boxList, defOf = storage.boxList, storage.defOf
  local gen2_mons = lib("gen12/gen2_mons")
  local gen2EnsureStats = gen2_mons.gen2EnsureStats
  local gen2InsertPartySlot = gen2_mons.gen2InsertPartySlot
  local gen2Mail, monHoldsMail = gen2_mons.gen2Mail, gen2_mons.monHoldsMail

  return function(game, self, parts)
    local capacity, index, list = parts.capacity, parts.index, parts.list
    local say = parts.say

    -- The mon leaves its array at once, so every count on screen stays true.
    local function grab()
      local set, i = list(), index()
      local mon = set[i]
      if not mon then return end
      -- the party may not be emptied (bills_pc.asm refuses the last mon)
      if self.mode == "party" and #game.save.party <= 1 then
        say(Strings("THAT'S YOUR LAST ONE!"))
        return
      end
      -- Gen 2: a boxed mon has no party slot for its letter, so the vanilla PC
      -- refuses this too (src/core/gen2/Boxes.lua).
      if self.mode == "party" and isGen2(game) and monHoldsMail(mon) then
        say(Strings("Remove MAIL."))
        return
      end
      table.remove(set, i)
      -- the letters behind the departing mon shift up one slot
      if self.mode == "party" and isGen2(game) then
        local Mail = gen2Mail()
        if Mail then Mail.removeSlot(game.save, i) end
      end
      self.held = { mon = mon, from = self.mode }
    end

    -- box_struct carries no stat block, so a mon from an imported .sav reaches
    -- the party with mon.stats nil and the HP bar nil-indexes it.
    local function ensureStats(mon)
      if isGen2(game) then
        pcall(gen2EnsureStats, game, mon)
        return
      end
      pcall(Stats.ensure, defOf(game, mon), mon)
    end

    local function playLandingCry(mon)
      if not placeCryOn() then return end
      -- an egg has no voice yet, and the hatchling's cry names it (#8)
      if mon.isEgg then return end
      pcall(Sound.playCry, game.data, mon.species)
    end

    -- Appends the carried mon to a pane, or does nothing when that is full.
    local function dropInto(set, cap)
      if #set >= cap then return false end
      local held = self.held.mon
      local toParty = set == game.save.party
      if toParty and isGen2(game) then gen2InsertPartySlot(game, #set + 1) end
      set[#set + 1] = held
      if toParty then ensureStats(held) end
      playLandingCry(held)
      self.held = nil
      return true
    end

    -- On an occupied slot the two trade places, as in Ruby. On an empty one the
    -- mon appends: a box is a compact array.
    -- Gold refuses to box the last mon that can still fight
    -- (Boxes.canDeposit, src/core/gen2/Boxes.lua), not just the last mon.
    local function boxesLastFighter(mon)
      if not (isGen2(game) and mon and (mon.hp or 0) > 0 and not mon.isEgg) then return false end
      for _, m in ipairs(game.save.party or {}) do
        if (m.hp or 0) > 0 and not m.isEgg then return false end
      end
      return true
    end

    local function place()
      local set, i = list(), index()
      local held = self.held.mon
      local sitting = set[i]
      if self.mode == "box" and boxesLastFighter(held) then
        say(Strings("THAT'S YOUR LAST ONE!"))
        return
      end
      if sitting then
        -- grab()'s MAIL guard again, for the mon this swap displaces
        if self.mode == "party" and isGen2(game) and monHoldsMail(sitting) then
          say(Strings("Remove MAIL."))
          return
        end
        set[i] = held
        if self.mode == "party" then
          ensureStats(held)
          -- The mon at slot i just left and `held` never carries mail, so the
          -- slot's letter is cleared rather than swapped.
          if isGen2(game) then
            local Mail = gen2Mail()
            if Mail then Mail.clear(game.save, i) end
          end
        end
        playLandingCry(held)
        self.held = { mon = sitting, from = self.mode }
        return
      end
      if not dropInto(set, capacity()) then
        say(self.mode == "box" and Strings("THE BOX IS FULL!")
                                or Strings("YOUR PARTY IS FULL!"))
      end
    end

    -- Puts the carried mon back where it came from, else in the other pane, and
    -- refuses rather than overflowing a full box.
    local function stow()
      -- place()'s guard: B must not box Gold's last fighter either
      local lastFighter = boxesLastFighter(self.held.mon)
      local function box()
        return not lastFighter and dropInto(boxList(game), Boxes.CAPACITY)
      end
      local function party() return dropInto(game.save.party, Party.MAX) end
      local done
      if self.held.from == "box" then done = box() or party() else done = party() or box() end
      if not done then say(Strings("NO ROOM ANYWHERE!")) end
      return done
    end

    -- The screen is going away, so refusing would lose the mon: any box will do.
    local function stowAnywhere()
      if stow() then return end
      if Boxes.deposit(game.save, self.held.mon) then self.held = nil end
    end

    -- Moves everything ticked into the current box, in order, or nothing at all.
    local function moveTicked()
      if not self.manyBox then return end
      local from = game.save.boxes[self.manyBox] or {}
      local picked = {}
      for i in pairs(self.many) do picked[#picked + 1] = i end
      table.sort(picked)
      if #picked == 0 then
        say(Strings("TICK SOME FIRST."))
        return
      end
      local target = game.save.currentBox
      if target == self.manyBox then
        say(Strings("PICK ANOTHER BOX."))
        return
      end
      local into = game.save.boxes[target] or {}
      if #into + #picked > Boxes.CAPACITY then
        say(Strings("BOX %d HAS NO ROOM.", target))
        return
      end
      -- from the end backwards, so the earlier indices stay valid
      local moving = {}
      for k = #picked, 1, -1 do
        local mon = table.remove(from, picked[k])
        if mon then table.insert(moving, 1, mon) end
      end
      for _, mon in ipairs(moving) do into[#into + 1] = mon end
      game.save.boxes[target] = into
      self.many = {}
      self.manyBox = target
      say(Strings("MOVED %d TO BOX %d.", #moving, target))
    end

    -- Back, and only back: put down what is carried, then leave MARK MODE, then
    -- leave the screen.
    local function back()
      if self.held then
        if stow() then say(Strings("PUT IT BACK.")) end
      elseif self.markMode then
        self.markMode = false
      elseif self.compare then
        self.compare = nil
      else
        game.stack:pop()
      end
    end

    parts.grab = grab
    parts.ensureStats = ensureStats
    parts.place = place
    parts.moveTicked = moveTicked
    parts.back = back
    parts.stowAnywhere = stowAnywhere
  end
end
