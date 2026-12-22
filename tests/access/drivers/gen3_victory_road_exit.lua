-- FireRed and LeafGreen's Victory Road, from 2F's middle stairs (34,9) on a floor
-- nobody has touched, to the exit to Route 23 by one auto-walk command and the walks it
-- starts.  The way: up to 3F, a boulder into 3F's hole, down the hole after it, that
-- boulder onto 2F's second switch, through the barrier it opens, up the stairs behind
-- it, across 3F's east side and down to the exit (it ended on 3F with "No route" until
-- 2026-12-21).  Harness: party with Strength, teleport, battles.  Silent; PASS and FAIL.
return function(game)
  local L = dofile("tests/access/drivers/gen3_nav_lib.lua").new(game)
  local U, AutoWalk = L.U, L.AutoWalk
  local BoulderWalk = require("src.access.nav.BoulderWalk")
  local SwitchWalk = require("src.access.nav.SwitchWalk")
  if not L.boot() then U.log("RESULT", "gen3_victory_road_exit", "NO CHECKS -- no game") return end
  if require("src.access.nav.gen3.GameData").isHoenn() then
    U.log("RESULT", "gen3_victory_road_exit", "NO CHECKS -- FireRed and LeafGreen only")
    return
  end
  L.giveParty(9, 90, { "SURF", "STRENGTH", "CUT" }, { "SURF", "STRENGTH", "CUT", "WATERFALL", "ROCK_SMASH", "FLASH" })
  L.setVar(0x4020, 60000) -- a long Repel
  game.options.firered = game.options.firered or {}
  game.options.firered.accessAutoWalkSpeed = 8
  -- the floors as a new game has them: no switch pressed, 2F's second boulder still
  -- upstairs (FLAG_HIDE_VICTORY_ROAD_2F_BOULDER 88 set, ..._3F_BOULDER 89 clear)
  for var = 16485, 16487 do L.setVar(var, 0) end
  L.setFlag(88, true)
  L.setFlag(89, false)
  L.teleport("FR_VICTORY_ROAD_2F", tonumber(os.getenv("PX")) or 34, tonumber(os.getenv("PY")) or 9, "down")
  L.settle(120, true)
  local item = L.findLabel("Route 23", "warps")
  if not L.check(item ~= nil, "the exit to Route 23 is in 2F's warps") then return L.finish("gen3_victory_road_exit") end
  L.select(item, "warps")
  L.heard()
  AutoWalk.start(L.nav(), game, L.adapter())
  local last, said, trace = nil, {}, nil
  for frame = 1, 60000 do
    if not (AutoWalk.active() or BoulderWalk.active() or SwitchWalk.active()) and L.free() then break end
    if frame % 900 == 0 then L.heal() end
    local boulders = BoulderWalk._state()
    local own = boulders and (boulders.phase == "strength" or boulders.phase == "settling")
    if not L.battleStep() then
      if frame % 15 == 0 and not own and L.messageOpen() and not L.free() then L.tap("a", 2) else U.wait(1) end
    end
    if os.getenv("VR_TRACE") and frame % 20 == 0 then
      local b = BoulderWalk._state()
      local now = L.where() .. " " .. (b and (tostring(b.phase) .. " push " .. tostring(b.plan and (b.plan.standX .. "," .. b.plan.standY .. " " .. tostring(b.plan.direction or b.plan.dir))) .. " n" .. tostring(b.pushes)) or "-")
        .. (AutoWalk.active() and " walk" or "")
      if now ~= trace then trace = now U.log("TRACE", now) end
    end
    local map = L.pos()
    if map ~= last then last = map U.log("MAP", L.where()) end
    local heard = L.heard()
    if heard ~= "" then said[#said + 1] = heard U.log("SAID", L.where(), heard:sub(1, 200)) end
  end
  local all = table.concat(said, " | ")
  L.check(not all:find("No route", 1, true), "no \"No route\" on the way")
  L.check((L.pos()) == "FR_ROUTE_23", "the walk ended on Route 23: " .. L.where())
  L.finish("gen3_victory_road_exit")
end
