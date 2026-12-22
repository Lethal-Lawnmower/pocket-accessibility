-- A person who wanders: auto-walk must end beside them and facing them, so that A talks
-- at once (the Emerald playthrough's finding with Mr. Briney, who had walked on before
-- every press).  On Ruby, Sapphire or Emerald: Mr. Briney in his cottage; on FireRed or
-- LeafGreen: a walking person in Viridian City.  Four walks each: the walk must end
-- facing them with them staying put, and after the last one A must open their text.  Silent and isolated.
return function(game)
  local hoenn = require("src.access.nav.gen3.GameData").mapPrefix() ~= "FR_"
  local h = dofile(hoenn and "tests/access/drivers/rse_nav_lib.lua" or "tests/access/drivers/gen3_nav_lib.lua").new(game)
  local U = h.U
  if not h.boot() then return end
  h.giveParty()
  local map, x, y, pattern
  if hoenn then
    map, x, y, pattern = h.id("ROUTE104_MR_BRINEYS_HOUSE"), 5, 7, "Briney"
  else
    map, x, y, pattern = "FR_VIRIDIAN_CITY", 26, 27, nil
  end
  if hoenn then
    -- harness: Mr. Briney and Peeko are at home (hidden until the story brings them back)
    for _, name in ipairs({ "FLAG_HIDE_MR_BRINEY_ROUTE104_HOUSE", "FLAG_HIDE_BRINEYS_HOUSE_MR_BRINEY",
        "FLAG_HIDE_BRINEYS_HOUSE_PEEKO", "FLAG_HIDE_PEEKO_BRINEY_HOUSE" }) do
      local flag = h.GameData.flag(name)
      if flag then h.setFlag(flag, false) U.log("FLAG", name, flag) end
    end
  end
  h.check(h.teleport(map, x, y, "up"), "on " .. map)
  local Player = require("src.core.game3.player")
  local Message = require("src.ui.game3.message")
  local function moving(item)
    -- someone whose cell changes while the player stands still
    local x0, y0 = item.x, item.y
    for _ = 1, 400 do
      U.wait(1)
      local now = h.find(function(i) return i.id == item.id end, "npcs")
      if now and (now.x ~= x0 or now.y ~= y0) then return true end
    end
    return false
  end
  local target
  for _, item in ipairs(h.browse("npcs")) do
    U.log("NPC", tostring(item.label), item.x, item.y)
    if (pattern and tostring(item.label):find(pattern)) or (not pattern and not target and moving(item)) then target = item end
  end
  if hoenn and not target then
    for _, item in ipairs(h.browse("npcs")) do if moving(item) then target = item break end end
  end
  h.check(target ~= nil, "a wandering person is listed")
  if not target then return h.finish("gen3_moving_person") end
  U.log("TARGET", tostring(target.label))
  if hoenn then h.check(tostring(target.label):find("Briney") ~= nil, "named Mr. Briney, not by his sprite: " .. tostring(target.label)) end
  local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  for try = 1, 4 do
    local item = h.find(function(i) return i.id == target.id end, "npcs")
    local said = h.walkTo(item, { filter = "npcs", limit = 4000, trace = true })
    U.log("SAID", try, said)
    local now = h.find(function(i) return i.id == target.id end, "npcs")
    local d = DELTA[Player.facing] or { 0, 0 }
    local facing = now and Player.cellX + d[1] == now.x and Player.cellY + d[2] == now.y
    h.check(said:find("Arrived at", 1, true) ~= nil or said:find("is here", 1, true) ~= nil, "walk " .. try .. " arrived")
    h.check(facing == true, "walk " .. try .. " ends facing them (player " .. h.where() .. " facing "
      .. tostring(Player.facing) .. ", they are at " .. tostring(now and now.x) .. "," .. tostring(now and now.y) .. ")")
    -- Three seconds on, as long as a listener takes: either they are still beside the
    -- player and faced (the watch turned the player as they stepped round), or the
    -- player was told they moved away.  Then A must talk, or there is nothing to press.
    U.wait(180)
    local told = h.heard()
    local later = h.find(function(i) return i.id == target.id end, "npcs")
    local d2 = DELTA[Player.facing] or { 0, 0 }
    local faced = later and Player.cellX + d2[1] == later.x and Player.cellY + d2[2] == later.y
    U.log("LATER", try, "faced", tostring(faced), "told", told)
    h.check(faced or told:find("moved away", 1, true) ~= nil, "walk " .. try .. ": three seconds on, faced or told they moved away")
    if faced then
      h.tap("a", 8)
      local opened = false
      for _ = 1, 90 do
        U.wait(1)
        if not h.free() or Message.isOpen() then opened = true break end
      end
      h.check(opened, "walk " .. try .. ": A talks to them")
      U.log("TALK", try, h.heard())
      if hoenn then break end -- his text starts a scene
      h.settle(900, true)
    end
    -- walk away, so the next walk starts from a distance and they have time to move
    h.teleport(map, x, y, "up")
    U.wait(200)
  end
  h.finish("gen3_moving_person")
end
