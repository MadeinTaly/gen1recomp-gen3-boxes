-- Wallpapers, skins and pointers, patched into PcChrome
return function(mod, lib)
  local BoxStorageUI = require("src.ui.game3.box_storage_ui")
  local PcChrome = require("src.ui.game3.pc_chrome")
  local RsStorage = require("src.ui.game3.rs.storage_policy")
  local catalog = lib("gen3/catalog")
  local FIRST_ID, POINTERS = catalog.FIRST_ID, catalog.POINTERS
  local SHADOWS, SKINS = catalog.SHADOWS, catalog.SKINS
  local WALLPAPERS = catalog.WALLPAPERS
  local options = lib("gen3/options")
  local statTable = lib("gen3/stat_table")
  local chosen, find, option = options.chosen, options.find, options.option

local TINT_SHADER = [[
  extern vec3 lo; extern vec3 hi;
  extern number duo; extern number hue; extern number sat; extern number val;
  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 p = Texel(tex, tc);
    vec3 c = p.rgb;
    vec3 k = vec3(0.57735);
    float ch = cos(hue);
    float sh = sin(hue);
    c = c * ch + cross(k, c) * sh + k * dot(k, c) * (1.0 - ch);
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(vec3(l), c, sat) * val;
    c = mix(c, mix(lo, hi, clamp(l, 0.0, 1.0)), duo);
    return vec4(clamp(c, 0.0, 1.0), p.a) * color;
  }
]]

  local images = {}
  local function art(path)
    if images[path] == nil then
      local ok, img = pcall(function() return mod.assets:image(path) end)
      images[path] = ok and img or false
      if ok then img:setFilter("nearest", "nearest") end
    end
    return images[path] or nil
  end

  -- ------- wallpapers
  local function extraWallpapers() return option("gen3_wallpapers", true) ~= false end

  local drawWallpaper = PcChrome.drawWallpaper
  PcChrome.drawWallpaper = function(wallpaperId, walda, offsetX)
    local entry = extraWallpapers()
      and WALLPAPERS[(tonumber(wallpaperId) or 0) - FIRST_ID + 1]
    local img = entry and art("assets/gen3_wallpapers/" .. entry.file .. ".png")
    if not img then return drawWallpaper(wallpaperId, walda, offsetX) end
    local function paint()
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, 80 + (offsetX or 0), 16)
    end
    -- the same effect layer the engine's own wrapper puts a wallpaper on
    if PcChrome._effect and PcChrome.effectLayer then
      return PcChrome.effectLayer("wallpaper", paint)
    end
    paint()
  end

  -- ------- skins and pointers
  local function skin() return (find(SKINS, chosen("gen3_skin", "original"))) end
  local function pointer() return (find(POINTERS, chosen("gen3_pointer", "hand"))) end

  local tintShader -- the skin's recolour shader, defined with tinted() below
  -- The party drawer's textures are recoloured into copies once per skin, so
  -- the Pokemon icons on top keep their own colours.
  local TINTED = { "_partyDrawerBgImg", "_partySlotFilledImg", "_partySlotEmptyImg" }
  local copies = {}
  local function tintedCopy(img, sk)
    local key = tostring(img) .. "|" .. sk.id
    if copies[key] ~= nil then return copies[key] or nil end
    copies[key] = false
    pcall(function()
      local w, h = img:getDimensions()
      local canvas = love.graphics.newCanvas(w, h, { dpiscale = 1 })
      love.graphics.push("all")
      love.graphics.setCanvas(canvas)
      love.graphics.origin()
      love.graphics.clear(0, 0, 0, 0)
      love.graphics.setShader(tintShader(sk.tint))
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, 0, 0)
      love.graphics.pop()
      canvas:setFilter("nearest", "nearest")
      copies[key] = canvas
    end)
    return copies[key] or nil
  end
  local SWAPPED = { "_frameImg", "_bgImg", "_cursorImg",
                    "_partyDrawerBgImg", "_partySlotFilledImg", "_partySlotEmptyImg" }
  local native, ours = {}, {}
  local function apply()
    for _, field in ipairs(SWAPPED) do
      local cur = PcChrome[field]
      if cur ~= nil and cur ~= ours[field] then native[field] = cur end
    end
    local s, p = skin(), pointer()
    local rs = RsStorage.matches(BoxStorageUI._session)
    -- Ruby/Sapphire draw a different header in that spot: keep theirs
    ours._frameImg = not rs and s.panel and art("assets/gen3_ui/" .. s.panel .. ".png") or nil
    ours._bgImg = s.bg and art("assets/gen3_ui/" .. s.bg .. ".png") or nil
    ours._cursorImg = p.id ~= "hand" and art("assets/gen3_pointers/" .. p.id .. ".png") or nil
    for _, field in ipairs(TINTED) do
      ours[field] = s.tint and native[field] and tintedCopy(native[field], s) or nil
    end
    for _, field in ipairs(SWAPPED) do PcChrome[field] = ours[field] or native[field] end
  end

  local ensure = PcChrome.ensure
  PcChrome.ensure = function(...)
    local r = ensure(...)
    apply()
    return r
  end

  local shader
  function tintShader(t)
    if not (t and love.graphics.newShader) then return nil end
    if shader == nil then
      local ok, made = pcall(love.graphics.newShader, TINT_SHADER)
      shader = ok and made or false
    end
    if not shader then return nil end
    shader:send("lo", t.lo or { 0, 0, 0 }); shader:send("hi", t.hi or { 1, 1, 1 })
    shader:send("duo", t.duo or 0); shader:send("hue", t.hue or 0)
    shader:send("sat", t.sat or 1); shader:send("val", t.val or 1)
    return shader
  end
  local function tinted(draw)
    local t = skin().tint
    if not t or PcChrome._effect then return draw() end
    local shader = tintShader(t)
    if not shader then return draw() end
    local previous = love.graphics.getShader()
    love.graphics.setShader(shader)
    local ok, err = pcall(draw)
    love.graphics.setShader(previous)
    if not ok then error(err, 0) end
  end

  for _, name in ipairs({ "drawTopButtons", "drawWaveforms" }) do
    local original = PcChrome[name]
    PcChrome[name] = function(...)
      local args, n = { ... }, select("#", ...)
      local r
      tinted(function() r = original(unpack(args, 1, n)) end)
      return r
    end
  end

  -- The cart's PKMN DATA lettering, lifted off its grey bar: the glyph colours
  -- plus the dark outline pixels touching them.
  local lettering
  local function headerLettering(nat)
    if lettering ~= nil then return lettering or nil end
    lettering = false
    pcall(function()
      local canvas = love.graphics.newCanvas(80, 14, { dpiscale = 1 }) -- one pixel per pixel, whatever the window DPI
      love.graphics.push("all")
      love.graphics.setCanvas(canvas)
      love.graphics.origin() -- the frame's scale is still on the stack
      love.graphics.clear(0, 0, 0, 0)
      love.graphics.setShader()
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(nat, love.graphics.newQuad(0, 2, 80, 14, nat:getDimensions()), 0, 0)
      love.graphics.pop()
      local data = canvas:newImageData()
      local function glyph(x, y)
        if x < 0 or y < 0 or x >= 80 or y >= 14 then return false end
        local r, g, _, a = data:getPixel(x, y)
        return a > 0.5 and r > 0.9 and g > 0.6 -- white, (255,222,148), (247,173,82)
      end
      local out = love.image.newImageData(80, 14)
      for y = 0, 13 do
        for x = 0, 79 do
          local keep = glyph(x, y)
          if not keep then
            for dy = -1, 1 do for dx = -1, 1 do keep = keep or glyph(x + dx, y + dy) end end
          end
          if keep then out:setPixel(x, y, data:getPixel(x, y)) end
        end
      end
      lettering = love.graphics.newImage(out)
      lettering:setFilter("nearest", "nearest")
    end)
    return lettering or nil
  end

  local drawBackground = PcChrome.drawBackground
  PcChrome.drawBackground = function(frame, ...)
    if skin().bg then frame = math.floor((tonumber(frame) or 0) / 3) end
    return drawBackground(frame, ...)
  end

  -- The cart prints the card's text at fixed x 6, which a thick bezel covers.
  -- So the panel is drawn in two clipped passes, the card (y 80 on) shifted right.
  local drawLeftDataPanel = PcChrome.drawLeftDataPanel
  PcChrome.drawLeftDataPanel = function(...)
    local dx = skin().cardInset
    if not dx or not love.graphics.transformPoint then return drawLeftDataPanel(...) end
    local args, n = { ... }, select("#", ...)
    local sx, sy, sw, sh = love.graphics.getScissor()
    local function clip(x0, y0, x1, y1)
      local ax, ay = love.graphics.transformPoint(x0, y0)
      local bx, by = love.graphics.transformPoint(x1, y1)
      love.graphics.intersectScissor(ax, ay, bx - ax, by - ay)
    end
    local ok, err = pcall(function()
      clip(0, 0, 80, 80)
      drawLeftDataPanel(unpack(args, 1, n))
      love.graphics.setScissor(sx, sy, sw, sh)
      love.graphics.push()
      clip(0, 80, 80, 160)
      love.graphics.translate(dx, 0)
      drawLeftDataPanel(unpack(args, 1, n))
      love.graphics.pop()
    end)
    love.graphics.setScissor(sx, sy, sw, sh)
    if not ok then error(err, 0) end
  end

  -- SHOW IV/EV on the cart's own screen: over the picture, the one place in the
  -- panel all five carts leave without text.
  local dataPanel = PcChrome.drawLeftDataPanel
  PcChrome.drawLeftDataPanel = function(mon, ...)
    dataPanel(mon, ...)
    if statTable.on() and statTable.entries(mon) then statTable.draw(mon, 8, 16, true) end
  end

  local drawInterfaceFrame = PcChrome.drawInterfaceFrame
  PcChrome.drawInterfaceFrame = function(...)
    drawInterfaceFrame(...)
    -- a skin panel has a plain title bar: the cart's PKMN DATA goes on it
    local nat = native._frameImg
    if ours._frameImg and nat and PcChrome._frameImg == ours._frameImg then
      local img = headerLettering(nat)
      if img then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, 0, 2)
      end
    end
  end

  -- the shadow, drawn here at the skin's chosen strength instead of by the
  -- cart (pc_chrome.lua drawHandCursor: shadow sprite at x - 8, y + 12)
  local drawHandCursor = PcChrome.drawHandCursor
  PcChrome.drawHandCursor = function(x, y, state, showShadow, ...)
    local shadow = (find(SHADOWS, option("gen3_shadow", "soft")))
    if showShadow and shadow.alpha > 0 and PcChrome._shadowImg then
      love.graphics.setColor(1, 1, 1, shadow.alpha)
      love.graphics.draw(PcChrome._shadowImg, x - 8, y + 12)
      love.graphics.setColor(1, 1, 1, 1)
    end
    return drawHandCursor(x, y, state, false, ...)
  end

  local textColors = PcChrome.textColors
  PcChrome.textColors = function(...)
    local text, male, female = textColors(...)
    local t = skin().text
    if t and type(text) == "table" then
      text = { fg = { t.fg[1], t.fg[2], t.fg[3], 1 }, shadow = { t.shadow[1], t.shadow[2], t.shadow[3], 1 },
               bg = text.bg }
    end
    return text, male, female
  end

  return {
    extraWallpapers = extraWallpapers,
    apply = apply,
    art = art,
    skin = skin,
    tinted = tinted,
  }
end
