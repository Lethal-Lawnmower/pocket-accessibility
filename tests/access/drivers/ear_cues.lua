-- By ear: what the sonar and footsteps play on each puzzle floor. On every listed map
-- the driver asks the coordinator for the terrain of every cell (Navigation:terrainAt,
-- what the sonar sweep and the step cue use) and counts kind, cue and spoken label, so
-- a puzzle cell that sounds like plain floor shows as "default". All eleven games.
-- Silent; read the EAR lines. MAPS limits the maps (id fragments).
return function(game)
  local version = os.getenv("POKEPORT_VERSION")
  local gen = (version == "red" or version == "blue" or version == "yellow") and 1
    or (version == "gold" or version == "silver" or version == "crystal") and 2 or 3
  local isHoenn = version == "emerald" or version == "ruby" or version == "sapphire"
  local U, nav, teleport, maps, prefix
  if gen == 1 then
    U = dofile("tests/drivers/util.lua")
    if not U.newGame(game) then U.log("FAIL", "boot") return end
    game.save.repelSteps = 99999
    nav = function() return require("src.access.nav").coordinator() end
    teleport = function(id, x, y) U.teleport(game, id, x, y, "down") U.wait(40) end
    maps, prefix = game.data.maps, ""
  elseif gen == 2 then
    local L = dofile("tests/access/drivers/gen2_nav_lib.lua").new(game)
    U = L.U
    if not L.settle(2000, true) then U.log("FAIL", "boot") return end
    nav = L.nav
    teleport = function(id, x, y) L.teleport(id, x, y, "up") game.world.flashUsed = true end
    maps, prefix = game.data.gen2Maps, ""
  else
    local L = dofile(isHoenn and "tests/access/drivers/rse_nav_lib.lua" or "tests/access/drivers/gen3_nav_lib.lua").new(game)
    U = L.U
    if not L.boot() then U.log("FAIL", "boot") return end
    nav = L.nav
    teleport = function(id, x, y) L.teleport(id, x, y, "down") end
    maps, prefix = game.data.maps, ""
  end
  local fragments = ({
    { "SEAFOAM", "VICTORY_ROAD", "MANSION", "ROCKET_HIDEOUT", "SILPH_CO_5F", "VERMILION_GYM", "VIRIDIAN_GYM", "SAFFRON_GYM",
      "FUCHSIA_GYM", "CINNABAR_GYM", "WARDENS_HOUSE" },
    { "ICE_PATH", "BLACKTHORN_GYM", "CIANWOOD_GYM", "MAHOGANY_GYM", "SWITCH_ROOM", "ECRUTEAK_GYM", "BURNED_TOWER",
      "TEAM_ROCKET_BASE", "DRAGONS_DEN_B1F", "WHIRL_ISLAND_B1F", "SAFFRON_GYM", "TIN_TOWER_4F", "OLIVINE_LIGHTHOUSE_3F" },
    isHoenn and { "_GYM", "TRICK_HOUSE_PUZZLE", "SEAFLOOR_CAVERN_ROOM", "SKY_PILLAR", "MIRAGE_TOWER", "SHOAL_CAVE_LOW_TIDE_ICE",
      "NEW_MAUVILLE_INSIDE", "MAGMA_HIDEOUT_1F", "AQUA_HIDEOUT_B1F", "ROUTE134", "GRANITE_CAVE_B1F", "ROUTE119" }
      or { "VICTORY_ROAD", "SEAFOAM", "POKEMON_MANSION", "ROCKET_HIDEOUT", "SILPH_CO_5F", "_GYM", "MT_EMBER", "ICEFALL",
        "ROCKET_WAREHOUSE", "TANOBY_KEY", "LOST_CAVE_ENTRANCE", "DOTTED_HOLE_1F" },
  })[gen]
  local only = os.getenv("MAPS")
  local ids = {}
  for id, def in pairs(maps) do
    if type(id) == "string" and type(def) == "table" and def.warps and def.warps[1] and not id:find("BATTLE_", 1, true) then
      local wanted = false
      if only then for part in only:gmatch("%S+") do wanted = wanted or id:find(part, 1, true) ~= nil end
      else for _, part in ipairs(fragments) do wanted = wanted or id:find(part, 1, true) ~= nil end end
      if wanted then ids[#ids + 1] = id end
    end
  end
  table.sort(ids)
  local total = {}
  for _, id in ipairs(ids) do
    local warp = maps[id].warps[1]
    local ok, err = pcall(function()
      teleport(id, warp.x, gen == 3 and warp.y or warp.y)
      local coordinator = nav()
      local world = coordinator:worldForCommand()
      if not world then U.log("EAR", id, "SKIPPED: not on the map") return end
      local map = world.map
      local width = map.widthCells or map.width or 0
      local height = map.heightCells or map.height or 0
      local seen = {}
      for y = 0, height - 1 do
        for x = 0, width - 1 do
          local okT, t = pcall(coordinator.terrainAt, coordinator, world, x, y, {})
          if okT and type(t) == "table" then
            local key = tostring(t.kind) .. ">" .. tostring(t.cue) .. (t.label and (" \"" .. tostring(t.label) .. "\"") or "")
            seen[key] = (seen[key] or 0) + 1
            total[key] = (total[key] or 0) + 1
          end
        end
      end
      local parts = {}
      for key, count in pairs(seen) do
        if not key:find("^wall>") and not key:find("^default>default") then parts[#parts + 1] = key .. " x" .. count end
      end
      table.sort(parts)
      U.log("EAR", id, width .. "x" .. height, table.concat(parts, " ; "))
    end)
    if not ok then U.log("FAIL", id, tostring(err)) end
  end
  local parts = {}
  for key, count in pairs(total) do parts[#parts + 1] = key .. " x" .. count end
  table.sort(parts)
  U.log("RESULT", "TOTAL", "ear", #ids .. " maps | " .. table.concat(parts, " ; "))
  U.log("DONE")
end
