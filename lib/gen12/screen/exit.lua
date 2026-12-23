-- Leaving: the follower is respawned and BOX HEALS runs
return function(mod, lib)
  local Boxes = require("src.pokemon.Boxes")
  local Pokemon = require("src.pokemon.Pokemon")
  local settings = lib("gen12/settings")
  local healing, isGen2 = settings.healing, settings.isGen2
  local gen2Heal = lib("gen12/gen2_mons").gen2Heal

  return function(game, self, parts)
    -- ------- the follower
    --
    -- A follower is spawned once and keeps the old species, palette and shininess
    -- when the party changes under it, so it is respawned on the way out.
    local function refreshFollower()
      local ow = game.overworld or game.world
      if not ow then return end

      -- The engine's own (Yellow's Pikachu, Gold's companion through the Gen 2
      -- adapter). viaMapLoad = false puts it behind the player, not under.
      local ok, Follower = pcall(require, "src.world.PikachuFollower")
      if ok and type(Follower) == "table"
          and type(Follower.onMapEntered) == "function" then
        pcall(Follower.onMapEntered, game, ow, nil, false)
      end

      -- Wilds of Kanto keeps its own trailing entities, so it has to be asked
      -- through its own export.
      local okHandle, handle = pcall(mod.find, "overworld_wild_spawns")
      if not okHandle or not handle or not handle.exports then return end
      local syncAll = handle.exports.syncAll
      if type(syncAll) ~= "function" then return end

      -- syncAll always acts as a map entry, and with no walked trail that parks
      -- the followers on the player's cell (issue #3). So the cells are remembered
      -- and given back, the way that mod's own placeTrailerAt sets them, only for
      -- a trailer that came back standing on the player.
      local before = {}
      if type(ow.pokepcTrailers) == "table" then
        for i, npc in ipairs(ow.pokepcTrailers) do
          if type(npc) == "table" then
            before[i] = { x = npc.cellX, y = npc.cellY, facing = npc.facing }
          end
        end
      end

      pcall(syncAll, game, ow)

      pcall(function()
        local player = ow.player
        if not player or type(ow.pokepcTrailers) ~= "table" then return end
        for i, npc in ipairs(ow.pokepcTrailers) do
          local was = before[i]
          if type(npc) == "table" and was and was.x and was.y
              and npc.cellX == player.cellX and npc.cellY == player.cellY then
            npc.cellX, npc.cellY = was.x, was.y
            npc.px = was.x * 16
            npc.py = was.y * 16 + (npc._wildsDrawBias or 0)
            npc.targetX, npc.targetY = nil, nil
            npc.moving = false
            npc.progress = 0
            npc.hopStep = nil
            if was.facing then npc.facing = was.facing end
            local cells = ow.pokepcTrailCells
            if type(cells) == "table" and type(cells[i]) == "table" then
              cells[i].x, cells[i].y = was.x, was.y
            end
          end
        end
      end)
    end

    -- By identity: any swap, deposit or withdrawal moves at least one table.
    local function partySnapshot()
      local out = {}
      for i, mon in ipairs(game.save.party or {}) do out[i] = mon end
      return out
    end

    local function partyChangedFrom(before)
      local now = game.save.party or {}
      if #now ~= #before then return true end
      for i = 1, #now do
        if now[i] ~= before[i] then return true end
      end
      return false
    end

    self.partyAtOpen = partySnapshot()
    local saveAtOpen = game.save

    function self:exit()
      -- StateStack:pop/clear land here without back(): a mon still in hand is
      -- in neither the party nor a box and would leave the save with the screen.
      -- Loading a save swaps game.save before it pops the screens: the mon in
      -- hand belongs to the old save and would be a duplicate in the new one.
      if game.save ~= saveAtOpen then return end
      if self.held then pcall(parts.stowAnywhere) end

      -- not part of BOX HEALS: the follower is refreshed either way
      if partyChangedFrom(self.partyAtOpen or {}) then refreshFollower() end

      if not healing() then return end
      local gen2 = isGen2(game)
      for _, box in ipairs(Boxes.ensure(game.save)) do
        for _, mon in ipairs(box) do
          -- an old save's mon may miss the fields heal writes
          if gen2 then
            pcall(gen2Heal, game, mon)
          else
            pcall(Pokemon.heal, mon)
          end
        end
      end
    end
  end
end
