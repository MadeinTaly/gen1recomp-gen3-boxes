-- Standalone: luajit mods/gen3_box/tests/gen3_libs_test.lua
--
-- The mod is main.lua plus lib/. `require` does not resolve a mod's own files
-- in game, so this checks that every lib really arrives through the loader, and
-- that a missing or broken one is an error and not a silently inert mod.
package.path = "./?.lua;./?/init.lua;" .. package.path
if not _G.love then _G.love = require("tests.love_stub") end

local T = require("tests.modkit")
local FsIo = require("tests.fs_io")
local Data = require("src.core.Data")
Data:load()

local DIR = os.getenv("GEN3_BOX_DIR") or "mods/gen3_box"
local disk = FsIo.new(".")

-- The mod as mods/<folder>, recording the files read; `replaced` maps a path
-- inside the mod to other content, or to false for a file that is not there.
local function fsFor(folder, replaced)
  local prefix = "mods/" .. folder
  local reads = {}
  local function inside(path)
    if path == prefix then return "" end
    return path:sub(1, #prefix + 1) == prefix .. "/" and path:sub(#prefix + 2) or nil
  end
  local function real(path)
    local rel = inside(path)
    return rel and (rel == "" and DIR or DIR .. "/" .. rel) or path
  end
  local fs = {}
  function fs.read(path)
    local rel = inside(path)
    if rel then reads[rel] = true end
    local other = replaced and rel and replaced[rel]
    if other ~= nil then return other or nil end
    return disk.read(real(path))
  end
  function fs.write() return true end
  function fs.load(path) return disk.load(real(path)) end
  function fs.getInfo(path)
    if path == "mods" then return { type = "directory" } end
    return disk.getInfo(real(path))
  end
  function fs.getDirectoryItems(path)
    if path == "mods" then return { folder } end
    return disk.getDirectoryItems(real(path))
  end
  return fs, reads
end

local function load(generation, folder, replaced)
  local fs, reads = fsFor(folder or "gen3_box", replaced)
  -- a fresh table per load: the screens registry refuses an id twice
  local data = generation == 3 and T.sdk.gen3Data() or T.fixtures.fresh()
  local run = T.sdk.loadMods({ "mods/" .. (folder or "gen3_box") },
    { fs = fs, generation = generation, data = data })
  run.mod = run.loader.mods.gen3_box
  return run, reads
end

local libs = {}
local function collect(dir)
  for _, name in ipairs(disk.getDirectoryItems(DIR .. "/" .. dir)) do
    local rel = dir .. "/" .. name
    if name:find("%.lua$") then libs[#libs + 1] = rel else collect(rel) end
  end
end
collect("lib")
T.check(#libs > 20, "the libs are found on disk (" .. #libs .. ")")

-- ------- every lib is loaded by the generation it is for
do
  local run1, reads1 = load(1)
  T.eq(run1.mod and run1.mod.state, "loaded", "Gen 1 loads (" .. tostring(run1.errors[1]) .. ")")
  run1.release()
  local run3, reads3 = load(3)
  T.eq(run3.mod and run3.mod.state, "loaded", "Gen 3 loads (" .. tostring(run3.errors[1]) .. ")")
  -- the BOXES row only on the ordinary START menu: no PC in link, Union Room or Safari
  do
    local Runtime = require("src.mods.Runtime")
    local StartMenu = require("src.ui.game3.start_menu")
    local function rows(kind)
      StartMenu._kind = kind
      local out = Runtime.call("ui.start_menu.items", function(_, items) return items end,
        {}, { { id = "pokemon", label = "POKEMON" }, { id = "exit", label = "EXIT" } })
      for _, e in ipairs(out) do if e.id == "gen3_box" then return true end end
      return false
    end
    T.check(rows("normal"), "Gen 3: the START menu gains BOXES")
    T.check(not rows("safari"), "but not in the Safari Zone")
    T.check(not rows("union"), "nor in the Union Room")
    StartMenu._kind = nil
  end
  run3.release()
  for _, rel in ipairs(libs) do
    local in1, in3 = reads1[rel] == true, reads3[rel] == true
    if rel:find("^lib/gen12/") then
      T.check(in1 and not in3, rel .. " is loaded on Gen 1 and not on Gen 3")
    elseif rel:find("^lib/gen3/") then
      T.check(in3 and not in1, rel .. " is loaded on Gen 3 and not on Gen 1")
    else
      T.check(in1 and in3, rel .. " is loaded on both")
    end
  end
end

-- ------- no file requires another file of the mod
do
  local files = { "main.lua" }
  for _, rel in ipairs(libs) do files[#files + 1] = rel end
  for _, rel in ipairs(files) do
    local source = disk.read(DIR .. "/" .. rel)
    local bad = {}
    for name in source:gmatch("require%s*%(?%s*[\"\']([^\"\']+)[\"\']") do
      if not name:find("^src%.") then bad[#bad + 1] = name end
    end
    for name in source:gmatch("pcall%(require,%s*[\"\']([^\"\']+)[\"\']") do
      if not name:find("^src%.") then bad[#bad + 1] = name end
    end
    T.eq(#bad, 0, rel .. " requires engine modules only (" .. table.concat(bad, ", ") .. ")")
  end
end

-- ------- a lib that is missing or does not compile fails the mod, by name
for _, case in ipairs({ { 1, "lib/gen12/scenes/sea.lua" }, { 3, "lib/gen3/touch.lua" } }) do
  for what, content in pairs({ missing = false, broken = "return function(" }) do
    local run = load(case[1], nil, { [case[2]] = content })
    T.check(run.mod.state ~= "loaded", "a " .. what .. " " .. case[2] .. " fails the mod")
    T.check(tostring(run.errors[1]):find(case[2], 1, true) ~= nil,
      "and the error names it (" .. tostring(run.errors[1]) .. ")")
    run.release()
  end
end

-- ------- the folder a mod sits in is not always its id
--
-- The loader goes by the manifest, so a checkout in mods/<anything> runs: the
-- wallpapers have to be asked for where the mod is.
do
  local run = load(1, "my-box-checkout")
  T.eq(run.mod.state, "loaded", "the mod loads from a folder with another name")
  T.eq(run.loader.exports.gen3_box.wallpaperArt.SEA[2].layers[1].image,
    "mods/my-box-checkout/assets/wallpapers/sea_scribe_near.png",
    "and its wallpapers are read from that folder")
  run.release()
end

T.finish("gen3_libs")
