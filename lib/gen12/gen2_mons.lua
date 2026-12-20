-- What Gold keeps differently: mail, the stat block and healing
return function(mod, lib)
  local defOf = lib("gen12/storage").defOf

  -- ------- MAIL (Gen 2 only)
  --
  -- Gold keeps letters in save.mail.party keyed by party slot, not by mon
  -- (src/core/gen2/Mail.lua), so moving mons with table.insert/remove has to
  -- move the letters too.
  local function gen2Mail()
    local ok, Mail = pcall(require, "src.core.gen2.Mail")
    return ok and type(Mail) == "table" and Mail or nil
  end

  local function monHoldsMail(mon)
    local Mail = gen2Mail()
    return Mail ~= nil and Mail.monHoldsMail(mon) == true
  end

  -- The mirror of Mail.removeSlot for an arrival: shifts the letters from
  -- `slot` up one and clears it, so the newcomer never inherits one.
  local function gen2InsertPartySlot(game, slot)
    local Mail = gen2Mail()
    if not Mail then return end
    local party = Mail.state(game.save).party
    for i = Mail.PARTY_LENGTH, slot + 1, -1 do
      party[i] = party[i - 1]
    end
    party[slot] = nil
  end

  -- Fills only a missing stat block, like Stats.ensure does on Gen 1, with the
  -- Gen 2 formula (split Special).
  local function gen2EnsureStats(game, mon)
    if type(mon) ~= "table" or mon.stats ~= nil then return end
    local def = defOf(game, mon)
    if type(def) ~= "table" or type(def.baseStats) ~= "table" then return end
    local ok, Gen2Mon = pcall(require, "src.battle.gen2.Mon")
    if not ok or not Gen2Mon then return end
    local okStats, stats = pcall(Gen2Mon.stats, def.baseStats, mon.dvs,
      mon.level or 1, mon.statExp)
    if not okStats or type(stats) ~= "table" then return end
    mon.stats = stats
    mon.hp = math.max(0, math.min(tonumber(mon.hp) or stats.hp, stats.hp))
  end

  -- Pokemon.heal restores PP from src.core.Data, the Gen 1 singleton, and
  -- needs mon.stats; on Gold neither holds. HealParty's recipe on game.data.
  local function gen2Heal(game, mon)
    -- HealParty skips eggs: they have no stat block yet.
    if type(mon) ~= "table" or mon.isEgg then return end
    gen2EnsureStats(game, mon)
    if type(mon.stats) ~= "table" then return end
    mon.hp = mon.stats.hp
    mon.status = nil
    -- The engine's own refill: PP Up bonus capped at 7, Ups read off maxPp too.
    local okMon, Mon = pcall(require, "src.battle.gen2.Mon")
    if okMon and type(Mon) == "table" and Mon.restoreAllPp
       and pcall(Mon.restoreAllPp, mon, game.data) then
      return
    end
    local moves = game.data and game.data.moves
    if type(moves) ~= "table" or type(mon.moves) ~= "table" then return end
    for _, mv in ipairs(mon.moves) do
      local mdef = moves[mv.id]
      if mdef then
        mv.pp = mdef.pp + (mv.ppUps or 0) * math.floor(mdef.pp / 5)
      end
    end
  end

  return {
    gen2Heal = gen2Heal,
    gen2Mail = gen2Mail,
    monHoldsMail = monHoldsMail,
    gen2InsertPartySlot = gen2InsertPartySlot,
    gen2EnsureStats = gen2EnsureStats,
  }
end
