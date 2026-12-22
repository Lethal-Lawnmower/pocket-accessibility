-- FireRed, LeafGreen, Ruby, Sapphire and Emerald: on every puzzle map of the cartridge,
-- from beside its first warp, each of the map's other ways out and its last-listed
-- person reached by hand on spoken directions alone (tests/access/drivers/
-- manual_follow.lua). Where that fails, the same target from the same start by
-- auto-walk, so a line says whether only walking by hand is stuck. Harness setup
-- teleports and gives a party, badges and Flash. Silent; read the RESULT lines.
-- MAPS limits the maps (id fragments, space separated); MODE=auto runs auto-walk only.
return function(game)
  local version = os.getenv("POKEPORT_VERSION")
  local isHoenn = version == "emerald" or version == "ruby" or version == "sapphire"
  local L = dofile(isHoenn and "tests/access/drivers/rse_nav_lib.lua" or "tests/access/drivers/gen3_nav_lib.lua").new(game)
  local U, AutoWalk = L.U, L.AutoWalk
  local BoulderWalk = require("src.access.nav.BoulderWalk")
  local SwitchWalk = require("src.access.nav.SwitchWalk")
  local IceWalk = require("src.access.nav.IceWalk")
  local World = require("src.access.nav.gen3.World")
  local GameData = require("src.access.nav.gen3.GameData")
  local mode = os.getenv("MODE") or "manual"
  if not L.boot() then U.log("FAIL", "boot") return end
  if isHoenn then pcall(L.giveParty)
  else pcall(L.giveParty, 9, 90, { "SURF", "STRENGTH", "CUT" }, { "SURF", "STRENGTH", "CUT", "WATERFALL", "ROCK_SMASH", "FLASH" }) end
  if L.repel then pcall(L.repel) end
  -- the Silph Scope: Pokemon Tower's ghosts cannot be fought without it
  if not isHoenn and L.giveItem then pcall(L.giveItem, 359, 1) end
  local flash = GameData.flag("FLAG_SYS_USE_FLASH")

  local H = { game = game, U = U, heard = L.heard, nav = L.nav, pos = L.pos, tap = L.tap }
  local Player = require("src.core.game3.player")
  function H.free() return L.free() and not Player.moving and not L.messageOpen() end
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
          if L.messageOpen() then L.tap("a", 6) else U.wait(1) end
        end
      end
    end
    return H.free()
  end
  -- The game's own offer: face the water, tree, rock or boulder, press A, answer YES.
  function H.fieldMove(move, dir)
    H.follower.face(dir)
    L.tap("a", 10)
    H.settle(900)
    return true
  end
  function H.push(dir, line)
    local nav = H.nav()
    local on = type(nav.strengthActive) == "function" and nav:strengthActive()
    if not on then H.follower.face(dir) L.tap("a", 10) H.settle(900) end
    H.follower.pushOnce(dir)
  end
  function H.teleport(mapId, x, y)
    L.teleport(mapId, x, y, "down")
    if flash then pcall(L.setFlag, flash, true) end
    H.settle(600)
  end
  function H.items(filter) return (L.browse(filter)) end
  function H.autoWalk(item, filter)
    L.select(item, filter)
    L.heard()
    AutoWalk.start(L.nav(), game, L.adapter())
    local function walking() return AutoWalk.active() or BoulderWalk.active() or SwitchWalk.active() or IceWalk.active() end
    local done = false
    for frame = 1, 40000 do
      if not walking() then done = true break end
      if frame % 900 == 0 then pcall(L.heal) end
      local state = BoulderWalk._state() or SwitchWalk._state()
      local phase = state and state.phase
      if not L.battleStep() and frame % 15 == 0 and phase ~= "strength" and phase ~= "settling" and phase ~= "flipping"
         and L.messageOpen() then L.tap("a", 6) end
      U.wait(1)
    end
    if not done then BoulderWalk.stop() SwitchWalk.stop() IceWalk.stop() AutoWalk.stop() end
    if L.battleState() then L.endBattle() end
    H.settle(600)
    local text = L.heard()
    return (not done and "TIMED OUT " or (text:find("Arrived", 1, true) or text:find("all in place", 1, true)) and "ARRIVED " or "NOT ARRIVED ")
      .. "at " .. H.follower.key() .. " heard: " .. text:sub(-200)
  end
  local F = dofile("tests/access/drivers/manual_follow.lua").new(H)
  H.follower = F

  local fragments = isHoenn and {
    "_GYM", "TRICK_HOUSE_PUZZLE", "SEAFLOOR_CAVERN", "SKY_PILLAR", "MIRAGE_TOWER", "SHOAL_CAVE", "NEW_MAUVILLE", "VICTORY_ROAD",
    "MAGMA_HIDEOUT", "AQUA_HIDEOUT", "ABANDONED_SHIP", "GRANITE_CAVE", "FIERY_PATH", "JAGGED_PASS", "METEOR_FALLS", "MT_PYRE",
    "CAVE_OF_ORIGIN", "DESERT_RUINS", "ISLAND_CAVE", "ANCIENT_TOMB", "SEALED_CHAMBER", "SCORCHED_SLAB", "SAFARI_ZONE",
    "ROUTE119", "ROUTE120", "ROUTE110", "ROUTE111", "ROUTE114", "ROUTE115", "RUSTURF_TUNNEL", "PETALBURG_WOODS", "ARTISAN_CAVE", "DESERT_UNDERPASS",
  } or {
    "VICTORY_ROAD", "SEAFOAM", "POKEMON_MANSION", "ROCKET_HIDEOUT", "SILPH_CO", "_GYM", "MT_EMBER", "ICEFALL", "LOST_CAVE",
    "DOTTED_HOLE", "TANOBY", "ROCKET_WAREHOUSE", "ROCK_TUNNEL", "POWER_PLANT", "CERULEAN_CAVE", "SAFARI_ZONE", "POKEMON_TOWER",
    "MT_MOON", "DIGLETT", "SSANNE", "SS_ANNE", "BERRY_FOREST", "PATTERN_BUSH", "VIRIDIAN_FOREST", "WATER_PATH", "RUIN_VALLEY",
  }
  local only = os.getenv("MAPS")
  local ids = {}
  for id, def in pairs(game.data.maps) do
    if type(id) == "string" and type(def) == "table" and def.warps and def.warps[1] and not id:find("BATTLE_", 1, true)
       and not id:find("SECRET_BASE", 1, true) then
      local wanted = false
      if only then for part in only:gmatch("%S+") do wanted = wanted or id:find(part, 1, true) ~= nil end
      else for _, part in ipairs(fragments) do wanted = wanted or id:find(part, 1, true) ~= nil end end
      -- Trick House Puzzle 5 is a quiz floor: the dolls' questions are menus the test
      -- player does not answer, and a run sat in one until its time ran out
      if not only and id:find("TRICK_HOUSE_PUZZLE5", 1, true) then
        if wanted then U.log("RESULT", id, "SKIPPED: quiz floor, not walked by the test player") end
        wanted = false
      end
      if wanted then ids[#ids + 1] = id end
    end
  end
  table.sort(ids)
  U.log("RESULT", "maps", #ids)

  local function start(mapId)
    local def = game.data.maps[mapId]
    local first = def.warps[1]
    local view = World.plannedView(game, def)
    for _, d in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
      local x, y = first.x + d[1], first.y + d[2]
      if view and view:isWalkableCell(x, y) and not view:warpAt(x, y) then return x, y end
    end
    return first.x, first.y
  end
  local warpTarget = false
  local function good(outcome) return outcome:find("^ARRIVED") or (warpTarget and outcome:find("^LEFT MAP")) end
  local tally = { walks = 0, manual = 0, autoOnly = 0, neither = 0, autoWalks = 0 }
  local from = os.getenv("FROM")
  for _, mapId in ipairs(ids) do
    if not from or mapId >= from then
    local ok, err = pcall(function()
      local x, y = start(mapId)
      -- no wild battles: they are not what is tested, and a cave's cost most of a run
      pcall(function()
        local Runtime = require("src.core.game3.runtime")
        require("src.core.game3.field_semantics").setVar(Runtime.getSession(), "repelSteps", 60000)
      end)
      H.teleport(mapId, x, y)
      if (H.pos()) ~= mapId then U.log("RESULT", mapId, "SKIPPED: start left the map, now", F.key()) return end
      -- targets: other ways out (one per destination, at most four), then the last person
      local targets, seen = {}, {}
      for _, item in ipairs(H.items("warps")) do
        local name = tostring(item.label)
        if not seen[name] and #targets < 4 and not (math.abs((item.x or -9) - x) + math.abs((item.y or -9) - y) <= 1) then
          seen[name] = true
          targets[#targets + 1] = { "warps", item.id, tostring(item.description or item.label) }
        end
      end
      -- the person farthest from the start: a Gym's leader stands deepest
      local far, farDistance
      for _, person in ipairs(H.items("npcs")) do
        local distance = math.abs((person.x or x) - x) + math.abs((person.y or y) - y)
        if not far or distance > farDistance then far, farDistance = person, distance end
      end
      if far then targets[#targets + 1] = { "npcs", far.id, tostring(far.description or far.label) } end
      for _, target in ipairs(targets) do
        local function item()
          for _, candidate in ipairs(H.items(target[1])) do if candidate.id == target[2] then return candidate end end
        end
        H.teleport(mapId, x, y)
        local it = item()
        warpTarget = target[1] == "warps"
        if it then
          local outcome
          if mode == "auto" then outcome = H.autoWalk(it, target[1])
          else outcome = F.summary(F.follow(it, target[1], {})) end
          tally.walks = tally.walks + 1
          if good(outcome) then
            tally.manual = tally.manual + 1
            if os.getenv("MANUAL_ALL") then U.log("RESULT", mapId, mode, "ok", target[3], "=>", outcome) end
          elseif mode == "auto" then
            tally.neither = tally.neither + 1
            U.log("RESULT", mapId, "auto", "NOT", target[3], "=>", outcome)
          else
            H.teleport(mapId, x, y)
            it = item()
            local auto = it and H.autoWalk(it, target[1]) or "NOT ARRIVED target gone"
            if good(auto) then tally.autoOnly = tally.autoOnly + 1 else tally.neither = tally.neither + 1 end
            U.log("RESULT", mapId, good(auto) and "MANUAL-ONLY-STUCK" or "both-stuck", "from", x .. "," .. y, target[3], "| manual =>", outcome, "| auto =>", auto)
          end
        end
      end
    end)
    if not ok then U.log("FAIL", mapId, tostring(err)) end
    -- (running totals, so a run that is stopped part way can still be counted)
    U.log("MAPDONE", mapId, tally.manual .. " of " .. tally.walks)
    end
  end
  U.log("RESULT", "TOTAL", mode, tally.manual .. " of " .. tally.walks, "auto-only", tally.autoOnly, "neither", tally.neither)
  U.log("DONE")
end
