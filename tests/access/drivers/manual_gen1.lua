-- Red, Blue and Yellow: every puzzle floor reached two ways from the same start, by
-- auto-walk (MODE=auto) and by hand on spoken directions alone (MODE=manual, the
-- default; tests/access/drivers/manual_follow.lua). Harness setup teleports, gives a
-- party, badges and flags. Silent; read the RESULT lines. CASES limits the cases.
return function(game)
  local U = dofile("tests/drivers/util.lua")
  local Pokemon = require("src.pokemon.Pokemon")
  local Speech = require("src.access.Speech")
  local AutoWalk = require("src.access.nav.AutoWalk")
  local BoulderWalk = require("src.access.nav.BoulderWalk")
  local SwitchWalk = require("src.access.nav.SwitchWalk")
  local Nav = require("src.access.nav")
  local mode = os.getenv("MODE") or "manual"
  if not U.newGame(game) then U.log("FAIL", "never reached the overworld") return end
  local save = game.save
  local mon = Pokemon.new(game.data, "MEWTWO", 100)
  mon.moves = { { id = game.data.moves.PSYCHIC_M and "PSYCHIC_M" or "PSYCHIC", pp = 10 }, { id = "CUT", pp = 30 },
    { id = "SURF", pp = 15 }, { id = "STRENGTH", pp = 15 } }
  save.party = { mon }
  for _, badge in ipairs({ "BOULDERBADGE", "CASCADEBADGE", "THUNDERBADGE", "RAINBOWBADGE", "SOULBADGE", "MARSHBADGE",
      "VOLCANOBADGE", "EARTHBADGE" }) do
    save.inventory[badge] = 1
  end
  save.repelSteps = 99999
  game.speedOverride = 4

  local said = {}
  local say = Speech.say
  Speech.say = function(text, opts) said[#said + 1] = tostring(text) return say(text, opts) end
  local H = { game = game, U = U }
  function H.heard() local s = table.concat(said, " | ") said = {} return s end
  function H.nav() return Nav.coordinator() end
  function H.pos() local p = game.overworld.player return tostring(game.overworld.map.id), p.cellX, p.cellY end
  function H.free()
    return game.stack:top() == game.overworld and not game.overworld.transitioning and not game.overworld.player.moving
  end
  function H.tap(button, frames) U.tap(game, button) U.wait(frames or 4) end
  function H.settle(limit)
    local run = 0
    for _ = 1, limit or 600 do
      if H.free() then run = run + 1 if run >= 6 then return true end U.wait(1)
      else
        run = 0
        if game.stack:top() ~= game.overworld then U.tap(game, "a") U.wait(4) else U.wait(1) end
      end
    end
    return H.free()
  end
  -- Gen 1 has no A prompt for field moves: the player opens the party menu. The harness
  -- calls what that menu entry calls (Navigation's own stepInteraction does the same).
  function H.fieldMove(move, dir)
    H.follower.face(dir)
    local world, done = game.overworld, false
    if move == "Surf" then
      if world:useSurfFieldMove() == "ok" then
        local fx, fy = world.player:facingCell()
        world:trySurf(fx, fy)
        done = true
      end
    elseif move == "Cut" then
      if world:useCutFieldMove() == "ok" then
        local fx, fy = world.player:facingCell()
        done = world:tryCut(fx, fy) == true
      end
    end
    H.settle(600)
    return done
  end
  function H.push(dir, line)
    if not game.overworld.strengthActive then H.nav():startStrength(game.overworld) H.settle(600) end
    H.follower.pushOnce(dir)
  end
  local F = dofile("tests/access/drivers/manual_follow.lua").new(H)
  H.follower = F

  local function heal()
    mon.hp, mon.status = mon.stats.hp, nil
    for _, mv in ipairs(mon.moves) do mv.pp = 10 end
  end
  local function teleport(mapId, x, y)
    for _ = 1, 240 do if not game.overworld.transitioning then break end U.wait(1) end
    U.teleport(game, mapId, x, y, "down")
    for _ = 1, 240 do if not game.overworld.transitioning then break end U.wait(1) end
    U.wait(10) H.settle(600) heal()
  end
  local function items(filter)
    local snap = H.nav():captureWorld(filter)
    return snap and snap.browse or {}
  end
  local function find(filter, text)
    for _, item in ipairs(items(filter)) do
      if tostring(item.label):find(text, 1, true) then return item end
    end
  end
  local function describe(filter, pattern)
    local out = {}
    for _, item in ipairs(items(filter)) do
      local d = tostring(item.description or item.label)
      if not pattern or d:find(pattern) then out[#out + 1] = d end
    end
    return table.concat(out, " ; ")
  end
  local function autoWalk(item, filter, limit)
    local nav = H.nav()
    nav.browseFilter, nav.browseSelectionId = filter, item.id
    H.heard()
    AutoWalk.start(nav, game)
    local function walking() return AutoWalk.active() or BoulderWalk.active() or SwitchWalk.active() end
    for frame = 1, limit or 60000 do
      if not walking() then break end
      if frame % 900 == 0 then heal() end
      local helper = BoulderWalk.active() and BoulderWalk._state().phase or SwitchWalk.active() and SwitchWalk._state().phase
      if game.stack:top() ~= game.overworld and frame % 8 == 0 and helper ~= "strength" and helper ~= "flipping"
         and helper ~= "settling" then U.tap(game, "a") end
      U.wait(1)
    end
    local stuck = walking()
    if stuck then BoulderWalk.stop() SwitchWalk.stop() AutoWalk.stop() end
    for _ = 1, 120 do if not game.overworld.transitioning then break end U.wait(1) end
    local text = H.heard()
    return (stuck and "TIMED OUT " or (text:find("Arrived", 1, true) or text:find("all in place", 1, true)) and "ARRIVED " or "NOT ARRIVED ") .. "at " .. F.key()
      .. " heard: " .. text:sub(-260)
  end

  -- name, map, start ({x, y} or a warp's number), list filter, target label, setup
  local cases = {
    { "wardens", "WARDENS_HOUSE", 1, "objects", "Rare Candy" },
    { "vr1-ladder", "VICTORY_ROAD_1F", 1, "warps", "2F", function() save.flags.EVENT_VICTORY_ROAD_1_BOULDER_ON_SWITCH = nil end },
    { "vr1-hints", "VICTORY_ROAD_1F", 1, "hints", nil, function() save.flags.EVENT_VICTORY_ROAD_1_BOULDER_ON_SWITCH = nil end },
    { "vr3-hints", "VICTORY_ROAD_3F", 1, "hints" },
    { "vr2-hints", "VICTORY_ROAD_2F", 1, "hints" },
    { "vr2-ladder", "VICTORY_ROAD_2F", 1, "warps", "3F" },
    { "seafoam1-hints", "SEAFOAM_ISLANDS_1F", 1, "hints" },
    { "seafoamb1-hints", "SEAFOAM_ISLANDS_B1F", 1, "hints" },
    { "seafoamb2-hints", "SEAFOAM_ISLANDS_B2F", 1, "hints" },
    { "seafoamb3-hints", "SEAFOAM_ISLANDS_B3F", 1, "hints" },
    { "mansion1-stairs", "POKEMON_MANSION_1F", 1, "warps", "2F", function() save.flags.EVENT_MANSION_SWITCH_ON = nil end },
    { "mansion2-diary", "POKEMON_MANSION_2F", 1, "all", "Diary 2", function() save.flags.EVENT_MANSION_SWITCH_ON = nil end },
    { "mansionb1-key", "POKEMON_MANSION_B1F", 1, "all", "Secret Key", function() save.flags.EVENT_MANSION_SWITCH_ON = nil end },
    { "surge", "VERMILION_GYM", "door", "npcs", "Surge", function()
        save.flags.EVENT_1ST_LOCK_OPENED, save.flags.EVENT_2ND_LOCK_OPENED = nil, nil save.trashPuzzle = nil end },
    { "hideout-b2-stairs", "ROCKET_HIDEOUT_B2F", 1, "warps", "B3F" },
    { "hideout-b3-stairs", "ROCKET_HIDEOUT_B3F", 1, "warps", "B4F" },
    { "viridian-gym", "VIRIDIAN_GYM", "door", "npcs", "Giovanni" },
    { "saffron-gym", "SAFFRON_GYM", "door", "npcs", "Sabrina" },
    { "fuchsia-gym", "FUCHSIA_GYM", "door", "npcs", "Koga" },
    { "celadon-gym", "CELADON_GYM", "door", "npcs", "Erika" },
    { "cinnabar-gym", "CINNABAR_GYM", "door", "npcs", "Blaine" },
    { "silph-5f-key", "SILPH_CO_5F", 1, "all", "Card Key" },
    { "silph-7f-stairs", "SILPH_CO_7F", 1, "warps", "8F", function() save.inventory.CARD_KEY = 1 end },
    { "cut-tree", "VERMILION_CITY", "gymtree", "warps", "Vermilion Gym" },
    { "surf", "PALLET_TOWN", { 5, 16 }, "connections", "South" },
    { "seafoamb4-current", "SEAFOAM_ISLANDS_B4F", 1, "npcs", "Articuno" },
    { "rock-tunnel", "ROCK_TUNNEL_1F", 1, "warps", "B1F", function() save.flashLit = true end },
    { "safari-center", "SAFARI_ZONE_CENTER", 1, "all", "Nugget" },
    { "tower-6f", "POKEMON_TOWER_6F", 1, "warps", "7F", function() save.inventory.SILPH_SCOPE = 1 end },
    { "cerulean-cave", "CERULEAN_CAVE_1F", 1, "warps", "B1F" },
  }
  H.teleport, H.autoWalk = teleport, autoWalk
  H.items = items
  function H.startCell(mapId, start)
    local def = game.data.maps[mapId]
    if type(start) == "table" then return start[1], start[2] end
    if start == "door" then return def.warps[1].x, def.warps[1].y - 1 end
    if start == "gymtree" then return def.warps[1].x, def.warps[1].y + 1 end
    return def.warps[start].x, def.warps[start].y
  end
  F.runCases(cases, mode)
  U.log("DONE")
end
