-- SHOW IV/EV: the table on the PKMN DATA card and on the cart's own screen
return function(mod, lib)
  local Pokemon = require("src.core.game3.pokemon")
  local option = lib("gen3/options").option

  -- One 5x6 font for all five carts: their own small faces are 13 pixels tall
  -- and of different widths, and eight rows have to fit the cart's 64x64 screen.
  local GLYPHS = {
    ["0"] = "01110 10001 10001 10001 10001 01110", ["1"] = "00100 01100 00100 00100 00100 01110",
    ["2"] = "11110 00001 00001 01110 10000 11111", ["3"] = "11110 00001 01110 00001 00001 11110",
    ["4"] = "00110 01010 10010 11111 00010 00010", ["5"] = "11111 10000 11110 00001 00001 11110",
    ["6"] = "01110 10000 11110 10001 10001 01110", ["7"] = "11111 00001 00010 00100 00100 00100",
    ["8"] = "01110 10001 01110 10001 10001 01110", ["9"] = "01110 10001 10001 01111 00001 01110",
    A = "01110 10001 10001 11111 10001 10001", D = "11110 10001 10001 10001 10001 11110",
    E = "11111 10000 11110 10000 10000 11111", F = "11111 10000 11110 10000 10000 10000",
    H = "10001 10001 11111 10001 10001 10001", I = "01110 00100 00100 00100 00100 01110",
    K = "10001 10010 11100 10010 10001 10001", O = "01110 10001 10001 10001 10001 01110",
    P = "11110 10001 10001 11110 10000 10000", S = "01111 10000 01110 00001 00001 11110",
    T = "11111 00100 00100 00100 00100 00100", V = "10001 10001 10001 10001 01010 00100",
  }
  local STATS = { { "HP", "hp" }, { "ATK", "atk" }, { "DEF", "def" },
                  { "SPA", "spa" }, { "SPD", "spd" }, { "SPE", "spe" } }

  local function on() return option("gen3_ivev", true) ~= false end

  -- { label, IV, EV } eight times: the heading, the six stats, the EV total.
  -- None for an egg: its IVs would tell what hatches.
  local function entries(mon)
    if type(mon) ~= "table" or Pokemon.isEgg(mon) then return nil end
    local ivs, evs = mon.ivs or {}, mon.evs or {}
    local out, total = { { "", "IV", "EV" } }, 0
    for _, stat in ipairs(STATS) do
      local ev = tonumber(evs[stat[2]]) or 0
      total = total + ev
      out[#out + 1] = { stat[1], tostring(tonumber(ivs[stat[2]]) or 0), tostring(ev) }
    end
    out[#out + 1] = { "TOT", "", tostring(total) }
    return out
  end

  local function print5x6(text, right, y)
    local x = right - #text * 6 + 1
    for ch in text:gmatch(".") do
      local row = 0
      for bits in GLYPHS[ch]:gmatch("%d+") do
        for from, run in bits:gmatch("()(1+)") do
          love.graphics.rectangle("fill", x + from - 1, y + row, #run, 1)
        end
        row = row + 1
      end
      x = x + 6
    end
  end

  -- `tall` is 64x64, a row per stat; else 168x28, a column per stat
  local function draw(mon, x, y, tall)
    local previous = love.graphics.getShader and love.graphics.getShader()
    if love.graphics.setShader then love.graphics.setShader() end
    love.graphics.setColor(0.09, 0.1, 0.16, 1)
    love.graphics.rectangle("fill", x, y, tall and 64 or 168, tall and 64 or 28)
    for i, entry in ipairs(entries(mon) or {}) do
      for part, text in ipairs(entry) do
        if part == 1 or i == 1 then love.graphics.setColor(1, 0.87, 0.58, 1)
        else love.graphics.setColor(1, 1, 1, 1) end
        if tall then
          print5x6(text, x + ({ 2 + #text * 6, 40, 63 })[part], y + 1 + (i - 1) * 8)
        else
          print5x6(text, x + (i == 1 and 14 or 12 + (i - 1) * 22), y + 2 + (part - 1) * 9)
        end
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
    if love.graphics.setShader then love.graphics.setShader(previous) end
  end

  return { on = on, entries = entries, draw = draw }
end
