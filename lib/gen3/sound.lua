-- Sounds, through the cart's own players
return function(mod, lib)
  local option = lib("gen3/options").option

  local function se(name)
    pcall(function()
      require("src.core.game3.audio").playSe(require("src.core.game3.se_ids")[name])
    end)
  end

  local function refuse() se("SE_FAILURE") end

  local function cry(mon)
    if option("placeCry", true) == false or not mon then return end
    pcall(function()
      local Pokemon = require("src.core.game3.pokemon")
      if Pokemon.isEgg(mon) then return end   -- the cry would name the hatchling
      require("src.core.game3.audio").playCry(Pokemon.speciesOf(mon))
    end)
  end

  return {
    se = se,
    cry = cry,
    refuse = refuse,
  }
end
