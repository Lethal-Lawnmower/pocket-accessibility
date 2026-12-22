-- A target on the far half of a route that a field move would reach directly and
-- anyone reaches through another place: FireRed and LeafGreen's Route 2 from its
-- south end to the Pewter City edge is through Viridian Forest (it said "Needs Cut
-- and Cascade Badge", found by frlg_walkthrough 2026-12-21).  A party with no field
-- moves, no badges.  Silent and isolated; read PASS and FAIL.
return function(game)
  local h = dofile("tests/access/drivers/gen3_nav_lib.lua").new(game)
  local U = h.U
  if not h.boot() then U.log("RESULT", "gen3_way_round", "NO CHECKS -- no game") return end
  if require("src.access.nav.gen3.GameData").isHoenn() then U.log("RESULT", "gen3_way_round", "NO CHECKS -- FireRed and LeafGreen only") return end
  h.giveParty(6, 60, {}, {})
  h.teleport("FR_ROUTE_2", 10, 78, "up")
  h.wait(30)
  local item = h.find(function(entry) return tostring(entry.label):find("connection to Pewter City", 1, true) end, "connections")
  if not h.check(item ~= nil, "Pewter City's edge is in Route 2's list") then return h.finish("gen3_way_round") end
  local said = ""
  for leg = 1, 8 do
    said = h.walkTo(item, { filter = "connections", limit = 20000, answer = "a" })
    U.log("LEG", leg, h.where(), said:sub(-200))
    h.settle(600, true)
    if said:find("Arrived at North connection", 1, true) or said:find("Needs ", 1, true) or said:find("No route", 1, true) then break end
    item = h.find(function(entry) return tostring(entry.label):find("connection to Pewter City", 1, true) end, "connections") or item
  end
  h.check(not said:find("Needs ", 1, true), "no field move is asked for: " .. said:sub(-120))
  local map, _, y = h.pos()
  h.check(map == "FR_ROUTE_2" and y <= 1, "the walk ended on Route 2's north edge: " .. h.where())
  h.finish("gen3_way_round")
end
