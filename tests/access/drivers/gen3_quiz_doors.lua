-- Cinnabar Gym on a new game (FireRed, LeafGreen): Blaine is behind doors the quiz
-- machines open.  Auto-walk to him says so, as Red does, instead of "No route"; the
-- first Quiz Machine is in the list and can be walked to.  Harness teleport and party.
-- Silent and isolated; read PASS and FAIL.
return function(game)
  local h = dofile("tests/access/drivers/gen3_nav_lib.lua").new(game)
  local U = h.U
  if not h.boot() then U.log("RESULT", "gen3_quiz_doors", "NO CHECKS -- no game") return end
  if require("src.access.nav.gen3.GameData").isHoenn() then U.log("RESULT", "gen3_quiz_doors", "NO CHECKS -- FireRed and LeafGreen only") return end
  h.giveParty()
  h.teleport("FR_CINNABAR_ISLAND_GYM", 24, 22, "up")
  h.wait(30)
  local blaine = h.find(function(entry) return tostring(entry.label):find("Blaine", 1, true) end, "npcs")
  if h.check(blaine ~= nil, "Blaine is in the list") then
    local said = h.walkTo(blaine, { filter = "npcs", limit = 600 })
    h.check(said:find("Behind doors the quiz machines open", 1, true) ~= nil, "the refusal names the quiz doors: " .. said:sub(-120))
  end
  local machine = h.find(function(entry) return tostring(entry.label):find("Quiz Machine", 1, true) end, "signposts")
  if h.check(machine ~= nil, "a Quiz Machine is in the list") then
    local said = h.walkTo(machine, { filter = "signposts", limit = 3000 })
    h.check(said:find("Arrived at", 1, true) ~= nil, "auto-walk reaches a Quiz Machine: " .. said:sub(-120))
  end
  h.finish("gen3_quiz_doors")
end
