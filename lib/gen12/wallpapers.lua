-- The wallpapers: the scenes, and who drew each of their styles. A contest entry
-- is a file in assets/wallpapers/ and a line in WALLPAPER_ART.
return function(mod, lib)
  -- One entry per scene, with a pattern (lib/gen12/scenes.lua) and a
  -- four-colour palette. The colours are authored here, none come from a ROM.
  -- PLAIN has no palette at all, so an untouched box draws no scene.
  local WALLPAPERS = {
    { id = "PLAIN",  pattern = "PLAIN",  palette = nil },
    { id = "SEA",    pattern = "SEA",
      palette = { { 232, 246, 252 }, { 150, 205, 232 }, { 70, 140, 190 }, { 20, 60, 100 } } },
    { id = "FOREST", pattern = "FOREST",
      palette = { { 236, 248, 232 }, { 168, 214, 150 }, { 88, 150, 84 }, { 30, 70, 40 } } },
    { id = "SKY",    pattern = "SKY",
      palette = { { 240, 250, 255 }, { 186, 224, 248 }, { 120, 178, 226 }, { 50, 96, 150 } } },
    { id = "CAVE",   pattern = "CAVE",
      palette = { { 198, 247, 255 }, { 103, 165, 189 }, { 40, 76, 108 }, { 12, 22, 43 } } },
    { id = "CITY",   pattern = "CITY",
      palette = { { 254, 226, 166 }, { 152, 163, 207 }, { 73, 82, 131 }, { 24, 31, 59 } } },
    { id = "SNOW",   pattern = "SNOW",
      palette = { { 250, 252, 255 }, { 216, 230, 244 }, { 158, 184, 212 }, { 70, 96, 130 } } },
    { id = "NIGHT",  pattern = "NIGHT",
      palette = { { 30, 30, 40 }, { 70, 70, 92 }, { 140, 140, 168 }, { 226, 226, 240 } } },
    -- Memphis prints use the first colour as their backdrop and the next two
    -- as contrasting inks; the painter adds ivory, yellow and black accents.
    { id = "90S",    pattern = "90S",
      palette = { { 152, 115, 195 }, { 246, 142, 185 }, { 71, 209, 194 }, { 47, 31, 80 } } },
    -- Two of these run their ramp backwards, as NIGHT does: dark scenes.
    { id = "DESERT", pattern = "DESERT",
      palette = { { 252, 238, 208 }, { 240, 196, 130 }, { 202, 142, 86 }, { 116, 72, 52 } } },
    { id = "VOLCANO", pattern = "VOLCANO",
      palette = { { 38, 26, 32 }, { 92, 44, 52 }, { 208, 96, 44 }, { 252, 206, 128 } } },
    { id = "SPACE",  pattern = "SPACE",
      palette = { { 14, 12, 30 }, { 54, 46, 96 }, { 128, 118, 196 }, { 238, 238, 255 } } },
    { id = "CASTLE", pattern = "CASTLE",
      palette = { { 255, 225, 165 }, { 150, 144, 166 }, { 71, 79, 105 }, { 22, 27, 48 } } },
    { id = "SAKURA", pattern = "SAKURA",
      palette = { { 255, 244, 248 }, { 250, 202, 220 }, { 214, 126, 164 }, { 92, 60, 84 } } },
    { id = "STORM",  pattern = "STORM",
      palette = { { 226, 230, 238 }, { 150, 160, 180 }, { 84, 94, 118 }, { 34, 38, 52 } } },
    { id = "CIRCUIT", pattern = "CIRCUIT",
      palette = { { 16, 26, 24 }, { 30, 64, 58 }, { 92, 200, 150 }, { 206, 255, 226 } } },
    { id = "TRAIN",  pattern = "TRAIN",
      palette = { { 240, 236, 226 }, { 196, 188, 172 }, { 128, 122, 112 }, { 52, 50, 48 } } },
    -- FAVOURITE has no look of its own: it wears one of the wallpapers marked
    -- with SELECT. It stays last in the list.
    { id = "FAVE", pattern = "PLAIN", palette = nil },
  }
  local WALLPAPER_BY_ID = {}
  for _, w in ipairs(WALLPAPERS) do WALLPAPER_BY_ID[w.id] = w end

  -- ------- who drew it
  --
  -- Every scene starts with the one drawn in code and then lists the artists
  -- whose work ships with the mod. The name is the credit shown in the menu;
  -- licences are in THIRD_PARTY_NOTICES.md.
  local ART = "mods/gen3_box/assets/wallpapers/"

  -- A style is a list of layers, back to front: L(file, speed, still). Only a
  -- layer whose right edge continues into its left may have a speed;
  -- `tools/check_wallpaper.py` measures that, and the file names carry the
  -- verdict (_far and _near loop, _base and _still do not). Speed zero pans
  -- slowly across the spare width and turns back; `still = true` stops that too.
  --
  -- V(name, palette, pattern) is a drawn variant: the same scene in another
  -- palette, or another scene's pattern.
  local function V(name, palette, pattern)
    return { by = name, palette = palette, pattern = pattern }
  end

  local function L(image, speed, still)
    return { image = ART .. image, speed = speed or 0, still = still or nil }
  end

  local WALLPAPER_ART = {
    SEA    = { { by = "GEN3 BOX" },
               { by = "SCRIBE",    layers = { L("sea_scribe_near.png", 0.05) } },
               { by = "REACTOR",   layers = { L("sea_reactorcore_base.png", 0.06) } },
               V("GEN3 DEEP", { { 18, 40, 72 }, { 30, 74, 122 }, { 66, 140, 190 }, { 150, 220, 236 } }),
               V("GEN3 DAWN", { { 254, 238, 226 }, { 244, 186, 168 }, { 176, 132, 156 }, { 60, 52, 92 } }) },
    FOREST = { { by = "GEN3 BOX" },
               { by = "ANSIMUZ",   layers = { L("forest_ansimuz_still.png") } },
               { by = "MATIASVME", layers = { L("forest_matiasvme_base.png", 0.02),
                                              L("forest_matiasvme_near.png", 0.09) } },
               V("GEN3 AUTUMN", { { 252, 238, 214 }, { 232, 176, 100 }, { 186, 106, 56 }, { 74, 46, 34 } }),
               V("GEN3 NIGHT", { { 22, 32, 34 }, { 40, 62, 58 }, { 92, 130, 104 }, { 196, 226, 198 } }) },
    SKY    = { { by = "GEN3 BOX" },
               { by = "DUSTDFG",   layers = { L("sky_dustdfg_base.png"),
                                              L("sky_dustdfg_far.png", 0.05),
                                              L("sky_dustdfg_near.png", 0.11) } },
               { by = "FABINHOSC", layers = { L("sky_fabinhosc_still.png") } },
               { by = "GRUMPY",    layers = { L("sky_grumpydiamond_base.png", 0.02),
                                              L("sky_grumpydiamond_far.png", 0.06) } },
               V("GEN3 AURORA", { { 12, 18, 34 }, { 40, 72, 96 }, { 96, 214, 176 }, { 214, 246, 226 } }, "AURORA"),
               V("GEN3 DUSK", { { 254, 226, 196 }, { 244, 158, 128 }, { 156, 100, 140 }, { 44, 40, 78 } }) },
    CAVE   = { { by = "GEN3 BOX" },
               { by = "ADMURIN",   layers = { L("cave_admurin_near.png", 0.04) } },
               { by = "PWL",       layers = { L("cave_pwl_base.png", 0.02) } },
               { by = "JONATHAN",  layers = { L("cave_jonathan_base.png", 0.02) } },
               V("GEN3 ICE", { { 232, 244, 252 }, { 176, 208, 232 }, { 104, 146, 190 }, { 40, 56, 88 } }),
               V("GEN3 EMBER", { { 30, 22, 24 }, { 74, 44, 40 }, { 168, 92, 56 }, { 244, 196, 132 } }) },
    CITY   = { { by = "GEN3 BOX" },
               { by = "FABINHOSC", layers = { L("city_fabinhosc_still.png"),
                                              L("city_fabinhosc_base.png"),
                                              L("city_fabinhosc_near.png", 0.12) } },
               { by = "ANSIMUZ",   layers = { L("city_ansimuz_base.png", 0.02) } },
               { by = "ANSIMUZ 2", layers = { L("city_ansimuz2_base.png") } },
               V("GEN3 NEON", { { 16, 12, 32 }, { 62, 30, 88 }, { 214, 62, 150 }, { 92, 240, 236 } }),
               V("GEN3 DAWN", { { 252, 234, 222 }, { 232, 178, 168 }, { 152, 122, 148 }, { 52, 46, 70 } }) },
    SNOW   = { { by = "GEN3 BOX" },
               { by = "ADMURIN",   layers = { L("snow_admurin_base.png"),
                                              L("snow_admurin_still.png") } },
               { by = "EMCEE",     layers = { L("snow_emcee_base.png", 0.02) } },
               { by = "JETREL",    layers = { L("snow_jetrel_base.png", 0.02) } },
               { by = "TIOAIMAR",  layers = { L("snow_tioaimar_base.png", 0.02) } },
               { by = "RUBBERDUCK", layers = { L("snow_rubberduck_base.png", 0.02) } },
               V("GEN3 DUSK", { { 250, 226, 232 }, { 208, 178, 210 }, { 140, 128, 176 }, { 52, 50, 84 } }) },
    NIGHT  = { { by = "GEN3 BOX" },
               { by = "LEYREN",    layers = { L("night_leyren_base.png") } },
               { by = "LLGD",      layers = { L("night_llgd_base.png", 0.05) } },
               { by = "FRIDARUIZ", layers = { L("night_fridaruiz_base.png", 0.02) } },
               { by = "TIGITAL",   layers = { L("night_tigital_base.png", 0.03) } },
               V("GEN3 BLOOD", { { 26, 14, 20 }, { 72, 26, 36 }, { 160, 58, 62 }, { 244, 196, 168 } }),
               V("GEN3 MOSS", { { 14, 24, 22 }, { 34, 58, 50 }, { 84, 132, 104 }, { 206, 232, 200 } }) },
    ["90S"] = { { by = "GEN3 BOX" },
               V("GEN3 MINT", { { 117, 205, 183 }, { 250, 121, 143 }, { 128, 91, 194 }, { 28, 70, 70 } }),
               V("GEN3 SUNSET", { { 247, 164, 112 }, { 224, 81, 139 }, { 92, 131, 211 }, { 75, 40, 66 } }),
               V("GEN3 GRAPE", { { 69, 43, 108 }, { 250, 135, 192 }, { 94, 220, 202 }, { 27, 17, 46 } }),
               V("GEN3 MONO", { { 212, 212, 212 }, { 144, 144, 144 }, { 92, 92, 92 }, { 30, 30, 30 } }),
               V("GEN3 BLUE", { { 92, 155, 218 }, { 255, 151, 178 }, { 91, 225, 198 }, { 27, 48, 88 } }),
               V("GEN3 PINK", { { 235, 145, 180 }, { 129, 90, 194 }, { 66, 203, 187 }, { 73, 35, 72 } }),
               V("GEN3 PRISM", { { 59, 39, 99 }, { 240, 116, 175 }, { 64, 206, 203 }, { 24, 17, 43 } }, "90S_PRISM"),
               V("GEN3 PRISM MINT", { { 56, 131, 119 }, { 250, 134, 152 }, { 158, 223, 174 }, { 20, 49, 51 } }, "90S_PRISM"),
               V("GEN3 PRISM BLUE", { { 43, 83, 155 }, { 248, 126, 171 }, { 89, 201, 228 }, { 18, 32, 65 } }, "90S_PRISM"),
               V("GEN3 PRISM SUN", { { 182, 83, 68 }, { 252, 166, 100 }, { 102, 191, 205 }, { 61, 28, 41 } }, "90S_PRISM"),
               V("GEN3 PRISM ROSE", { { 166, 73, 117 }, { 249, 169, 189 }, { 88, 209, 187 }, { 58, 25, 60 } }, "90S_PRISM") },
    SAKURA = { { by = "GEN3 BOX" },
               V("GEN3 NIGHT", { { 26, 22, 44 }, { 62, 48, 86 }, { 176, 108, 154 }, { 250, 216, 232 } }),
               V("GEN3 DUSK", { { 252, 226, 214 }, { 244, 168, 156 }, { 186, 106, 132 }, { 70, 44, 68 } }),
               V("GEN3 SNOW", { { 252, 252, 254 }, { 218, 232, 244 }, { 152, 176, 206 }, { 66, 78, 104 } }),
               V("GEN3 EMBER", { { 254, 240, 216 }, { 246, 186, 108 }, { 208, 106, 62 }, { 78, 46, 40 } }) },
    STORM  = { { by = "GEN3 BOX" },
               V("GEN3 NIGHT", { { 22, 26, 40 }, { 52, 60, 84 }, { 108, 122, 156 }, { 208, 220, 240 } }),
               V("GEN3 DUSK", { { 242, 226, 226 }, { 190, 168, 178 }, { 122, 106, 128 }, { 46, 40, 56 } }),
               V("GEN3 SEA", { { 224, 240, 240 }, { 148, 190, 194 }, { 76, 122, 136 }, { 26, 46, 60 } }),
               V("GEN3 MONO", { { 240, 240, 240 }, { 170, 170, 170 }, { 100, 100, 100 }, { 30, 30, 30 } }) },
    CIRCUIT = { { by = "GEN3 BOX" },
               V("GEN3 AMBER", { { 26, 20, 12 }, { 62, 46, 22 }, { 210, 152, 48 }, { 254, 232, 176 } }),
               V("GEN3 BLUE", { { 12, 18, 34 }, { 28, 48, 88 }, { 82, 148, 232 }, { 206, 232, 255 } }),
               V("GEN3 RED", { { 26, 12, 16 }, { 64, 22, 30 }, { 208, 60, 66 }, { 252, 200, 196 } }),
               V("GEN3 MONO", { { 16, 16, 16 }, { 48, 48, 48 }, { 140, 140, 140 }, { 236, 236, 236 } }) },
    TRAIN  = { { by = "GEN3 BOX" },
               V("GEN3 NIGHT", { { 20, 22, 32 }, { 46, 50, 68 }, { 104, 108, 132 }, { 226, 228, 240 } }),
               V("GEN3 DUSK", { { 252, 226, 194 }, { 226, 162, 122 }, { 142, 100, 96 }, { 46, 38, 44 } }),
               V("GEN3 SNOW", { { 250, 252, 254 }, { 206, 220, 232 }, { 136, 156, 176 }, { 52, 60, 72 } }),
               V("GEN3 SEPIA", { { 246, 234, 206 }, { 204, 178, 140 }, { 138, 112, 82 }, { 56, 44, 34 } }) },
    DESERT = { { by = "GEN3 BOX" },
               { by = "EMCEE",     layers = { L("desert_emcee_base.png", 0.02),
                                              L("desert_emcee_near.png", 0.07) } },
               { by = "CETHIEL",   layers = { L("desert_cethiel_base.png", 0.02) } },
               { by = "BEVOULIIN", layers = { L("desert_bevouliin_base.png", 0.03) } },
               V("GEN3 DUSK", { { 254, 224, 196 }, { 240, 158, 122 }, { 168, 96, 116 }, { 52, 40, 66 } }),
               V("GEN3 MOON", { { 24, 26, 44 }, { 56, 58, 88 }, { 132, 128, 152 }, { 236, 232, 220 } }) },
    VOLCANO = { { by = "GEN3 BOX" },
               { by = "TIOAIMAR",  layers = { L("volcano_tioaimar_base.png", 0.02),
                                              L("volcano_tioaimar_near.png", 0.06) } },
               V("GEN3 ASH", { { 26, 24, 26 }, { 62, 58, 62 }, { 138, 128, 126 }, { 232, 224, 214 } }),
               V("GEN3 NIGHT", { { 14, 14, 26 }, { 44, 34, 62 }, { 168, 68, 92 }, { 250, 190, 120 } }),
               V("GEN3 EMBER", { { 30, 18, 14 }, { 84, 34, 22 }, { 220, 104, 32 }, { 254, 226, 150 } }) },
    SPACE  = { { by = "GEN3 BOX" },
               { by = "CLICKETY",  layers = { L("space_theclicketyboom_base.png", 0.03) } },
               { by = "RAWDANITSU", layers = { L("space_rawdanitsu_base.png") } },
               { by = "BONSAI",    layers = { L("space_bonsai_base.png", 0.04) } },
               { by = "SCREAMING", layers = { L("space_screaming_base.png", 0.02) } },
               V("GEN3 RED", { { 22, 10, 18 }, { 72, 24, 48 }, { 190, 74, 96 }, { 252, 222, 214 } }) },
    CASTLE = { { by = "GEN3 BOX" },
               { by = "JETREL",    layers = { L("castle_jetrel_base.png") } },
               { by = "RUBBERDUCK", layers = { L("castle_rubberduck_base.png") } },
               { by = "ANSIMUZ",   layers = { L("castle_ansimuz_base.png") } },
               V("GEN3 DUSK", { { 250, 226, 214 }, { 202, 170, 172 }, { 128, 106, 118 }, { 44, 38, 48 } }),
               V("GEN3 NIGHT", { { 22, 24, 36 }, { 50, 54, 74 }, { 112, 118, 146 }, { 226, 230, 244 } }) },
    PLAIN  = { { by = "GEN3 BOX" } },
    FAVE   = { { by = "GEN3 BOX" } },
  }

  local function artFor(paperId)
    return WALLPAPER_ART[paperId] or { { by = "GEN3 BOX" } }
  end

  return {
    WALLPAPER_BY_ID = WALLPAPER_BY_ID,
    artFor = artFor,
    WALLPAPERS = WALLPAPERS,
    WALLPAPER_ART = WALLPAPER_ART,
  }
end
