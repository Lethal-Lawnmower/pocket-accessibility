-- Gold, Silver and Crystal: every puzzle floor reached two ways from the same start, by
-- auto-walk (MODE=auto) and by hand on spoken directions alone (MODE=manual, the
-- default; tests/access/drivers/manual_follow.lua). Harness setup teleports and gives a
-- party and badges. Silent; read the RESULT lines. CASES limits the cases.
return function(game)
  local L = dofile("tests/access/drivers/gen2_nav_lib.lua").new(game)
  local U = L.U
  local AutoWalk = L.AutoWalk
  local BoulderWalk = require("src.access.nav.BoulderWalk")
  local SwitchWalk = require("src.access.nav.SwitchWalk")
  local mode = os.getenv("MODE") or "manual"
  if not L.settle(2000, true) then U.log("FAIL", "never reached the free world") return end
  L.giveParty("FERALIGATR", 80, { "SURF", "STRENGTH", "CUT", "WATERFALL" },
    { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" })
  game.save.repelSteps = 60000

  local H = { game = game, U = U, heard = L.heard, nav = L.nav, pos = L.pos, tap = L.tap }
  function H.free() return L.free() and not (game.world.player and game.world.player.moving) end
  function H.settle(limit)
    local run = 0
    for _ = 1, limit or 600 do
      if H.free() then
        run = run + 1
        if run >= 8 then return true end
        U.wait(1)
      else
        run = 0
        if not L.battleStep() then
          if game.stack:top() ~= nil then L.tap("a", 6) else U.wait(1) end
        end
      end
    end
    return H.free()
  end
  -- The game's own offer: face the water, tree or boulder, press A, answer YES.
  function H.fieldMove(move, dir)
    H.follower.face(dir)
    L.tap("a", 10)
    H.settle(900)
    return true
  end
  function H.push(dir, line)
    if not game.world.strengthActive then H.follower.face(dir) L.tap("a", 10) H.settle(900) end
    H.follower.pushOnce(dir)
  end
  function H.teleport(mapId, x, y)
    L.teleport(mapId, x, y, "up")
    game.world.flashUsed = true -- dark caves: Flash is the player's own step (decision 37)
    H.settle(600)
  end
  function H.items(filter) return (L.browse(filter)) end
  function H.startCell(mapId, start)
    if type(start) == "table" then return start[1], start[2] end
    -- "door": one step in from the map's first warp (a door mat fires when landed on)
    local warp = game.data.gen2Maps[mapId].warps[start == "door" and 1 or start]
    return warp.x, start == "door" and warp.y - 1 or warp.y
  end
  function H.autoWalk(item, filter)
    L.select(item, filter)
    L.heard()
    AutoWalk.start(L.nav(), game, L.adapter())
    local function walking() return AutoWalk.active() or BoulderWalk.active() or SwitchWalk.active() end
    local done = false
    for frame = 1, 60000 do
      if not walking() then done = true break end
      local bPhase = BoulderWalk.active() and BoulderWalk._state().phase
      local sPhase = SwitchWalk.active() and SwitchWalk._state().phase
      if L.battleStep() then
      elseif bPhase == "strength" or bPhase == "settling" or sPhase == "flipping" then U.wait(1)
      elseif frame % 12 == 0 and not AutoWalk.walking() and game.stack:top() ~= nil then L.tap("a", 4)
      else U.wait(1) end
    end
    if not done then BoulderWalk.stop() SwitchWalk.stop() AutoWalk.stop() end
    H.settle(600)
    local text = L.heard()
    return (not done and "TIMED OUT " or (text:find("Arrived", 1, true) or text:find("all in place", 1, true)) and "ARRIVED " or "NOT ARRIVED ") .. "at " .. H.follower.key()
      .. " heard: " .. text:sub(-260)
  end
  local F = dofile("tests/access/drivers/manual_follow.lua").new(H)
  H.follower = F

  local function clearFlags(...)
    local names = { ... }
    return function() for _, name in ipairs(names) do game.save.flags[name] = nil end end
  end
  F.runCases({
    { "cianwood-gym", "CIANWOOD_GYM", { 4, 16 }, "npcs", "Chuck" },
    { "blackthorn-gym", "BLACKTHORN_GYM_1F", { 4, 16 }, "npcs", "Clair" },
    { "blackthorn-2f-hints", "BLACKTHORN_GYM_2F", { 2, 7 }, "hints" },
    { "blackthorn-clair", "BLACKTHORN_GYM_1F", { 4, 16 }, "npcs", "Clair" },
    { "ice-path-1f", "ICE_PATH_1F", { 5, 20 }, "warps", "B1F" },
    { "ice-path-b1f-hints", "ICE_PATH_B1F", { 3, 14 }, "hints" },
    { "ice-path-b2f-mahogany", "ICE_PATH_B2F_MAHOGANY_SIDE", 1, "warps", "B3F" },
    { "ice-path-b3f", "ICE_PATH_B3F", 1, "warps", "Blackthorn" },
    { "ice-path-b2f-blackthorn", "ICE_PATH_B2F_BLACKTHORN_SIDE", 2, "warps", "1F" },
    { "mahogany-gym", "MAHOGANY_GYM", "door", "npcs", "Pryce" },
    { "underground-switches", "GOLDENROD_UNDERGROUND_SWITCH_ROOM_ENTRANCES", 1, "warps", "Warehouse" },
    { "ecruteak-gym", "ECRUTEAK_GYM", "door", "npcs", "Morty" },
    { "lighthouse", "OLIVINE_LIGHTHOUSE_1F", { 10, 15 }, "area", "6F" },
    { "burned-tower", "BURNED_TOWER_1F", "door", "all", "B1F" },
    { "burned-tower-b1f", "BURNED_TOWER_B1F", 1, "npcs", "." },
    { "rocket-base-b1f", "TEAM_ROCKET_BASE_B1F", 1, "warps", "B2F" },
    { "rocket-base-b2f", "TEAM_ROCKET_BASE_B2F", 1, "warps", "B3F" },
    { "radio-tower-3f", "RADIO_TOWER_3F", 1, "warps", "4F" },
    { "slowpoke-well", "SLOWPOKE_WELL_B1F", 1, "warps", "B2F" },
    { "union-cave", "UNION_CAVE_1F", 1, "warps", "Route 33" },
    { "ilex-forest", "ILEX_FOREST", { 5, 31 }, "warps", "Route 34" },
    { "whirl-island", "WHIRL_ISLAND_NW", 1, "warps", "." },
    { "dragons-den", "DRAGONS_DEN_B1F", 1, "warps", "Shrine" },
    { "mount-mortar", "MOUNT_MORTAR_1F_OUTSIDE", "door", "warps", "2F" },
    { "tin-tower-4f", "TIN_TOWER_4F", 1, "warps", "5F" },
    { "tin-tower-7f", "TIN_TOWER_7F", 1, "warps", "8F" },
    { "saffron-gym", "SAFFRON_GYM", "door", "npcs", "Sabrina" },
    { "fuchsia-gym", "FUCHSIA_GYM", "door", "npcs", "Janine" },
    { "vermilion-gym", "VERMILION_GYM", "door", "npcs", "Surge" },
    { "azalea-gym", "AZALEA_GYM", "door", "npcs", "Bugsy" },
    { "victory-road", "VICTORY_ROAD", "door", "warps", "Route 23" },
    { "tohjo-falls", "TOHJO_FALLS", 1, "warps", "Route 27" },
    { "dark-cave", "DARK_CAVE_VIOLET_ENTRANCE", 1, "warps", "Route 46" },
    { "sprout-tower", "SPROUT_TOWER_1F", { 9, 13 }, "area", "3F" },
  }, mode)
  U.log("DONE")
end
