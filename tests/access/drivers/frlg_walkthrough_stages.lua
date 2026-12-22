-- FireRed and LeafGreen's stages for the played walkthrough (rse_walkthrough.lua holds
-- the player: presses, the object list by its commands, battles by the menu, the
-- findings).  Same rules: no teleports, no flag or variable writes, no gifted party,
-- no healing by the harness.
--
-- Stages, each with a goal check read from the game's flags and variables: boot,
-- bedroom, oak, starter, rival_battle, viridian, parcel, pokedex, forest, pewter, brock.
return function(W)
  local game, L, U = W.game, W.L, W.U
  local finding, mark, since, wait, kind, press = W.finding, W.mark, W.since, W.wait, W.kind, W.press
  local flag, v, party, partyLine = W.flag, W.v, W.party, W.partyLine
  local onMap, mapName, playerName = W.onMap, W.mapName, W.playerName
  local advance, go, talkTo, visit, travel = W.advance, W.go, W.talkTo, W.visit, W.travel
  local conn, warp, exitTo, stage = W.conn, W.warp, W.exitTo, W.stage
  local spoken, saidFor = W.spoken, W.saidFor

  for index, name in ipairs({ "EMBER", "WATER GUN", "VINE WHIP", "TACKLE", "SCRATCH", "PECK", "QUICK ATTACK" }) do
    W.preferMoves[index] = name
  end
  for index = 8, #W.preferMoves do W.preferMoves[index] = nil end

  W.setStateLine(function()
    return ("pallet %d oak lab %d viridian mart %d old man %d dex %s badge1 %s"):format(
      v("VAR_MAP_SCENE_PALLET_TOWN_OAK"), v("VAR_MAP_SCENE_PALLET_TOWN_PROFESSOR_OAKS_LAB"),
      v("VAR_MAP_SCENE_VIRIDIAN_CITY_MART"), v("VAR_MAP_SCENE_VIRIDIAN_CITY_OLD_MAN"),
      tostring(flag("FLAG_SYS_POKEDEX_GET")), tostring(flag("FLAG_BADGE01_GET")))
  end)

  -- Title to the bedroom: the intro, the title, NEW GAME, the controls guide, the
  -- Pikachu pages, Oak's speech, BOY, a typed name, a rival's name picked from the list.
  stage("boot", nil, function()
    for _ = 1, 1200 do
      if game.phase == "boot" and game.boot then break end
      wait(1)
    end
    if game.phase ~= "boot" then return false, "the game never reached its boot screens" end
    local wantName = (os.getenv("WALK_NAME") or "ACE"):upper()
    local wantContinue = os.getenv("WALK_CONTINUE") == "1"
    local started = W.frame()
    local seen, namings, menus = {}, 0, setmetatable({}, { __mode = "k" })
    local function note(k)
      if not seen[k] then seen[k] = true U.log("BOOT", "screen", k) end
    end
    local handlers = {}
    function handlers.intro()
      note("intro")
      wait(40)
      if not since(0):find("Copyright", 1, true) then finding("silent", "the copyright card was up and nothing was said") end
      for _ = 1, 600 do
        if since(0):find("Intro", 1, true) or kind() ~= "intro" then break end
        wait(1)
      end
      L.tap("start", 20)
    end
    function handlers.title()
      note("title")
      local m = mark()
      for _ = 1, 900 do
        if since(m) ~= "" or kind() ~= "title" then break end
        wait(1)
      end
      if kind() ~= "title" then return end
      if not since(math.max(0, m - 3)):find("Press start", 1, true) then
        finding("silent", "the title never said that START can be pressed")
      end
      L.tap("start", 30)
    end
    function handlers.main_menu()
      note("main menu")
      local m = mark()
      for _ = 1, 120 do
        if since(m) ~= "" or kind() ~= "main_menu" then break end
        wait(1)
      end
      local said = since(math.max(0, m - 1))
      U.log("BOOT", "main menu heard:", said)
      if wantContinue and said:find("CONTINUE", 1, true) then
        W.setContinued(true)
        L.tap("a", 30)
        return
      end
      if not said:find("NEW GAME", 1, true) then
        for _ = 1, 4 do
          said = press("down", 30)
          if said:find("NEW GAME", 1, true) then break end
        end
      end
      if not said:find("NEW GAME", 1, true) then
        finding("menu", "NEW GAME was never read on the main menu; heard: " .. said)
        return
      end
      L.tap("a", 30)
    end
    function handlers.new_game(top)
      note("Oak's speech")
      local scene = top.key
      local menu = type(scene.win) == "table" and scene.win.menu or nil
      if type(menu) == "table" and type(menu.items) == "table" then
        if menus[menu] then L.tap("a", 20) return end
        menus[menu] = true
        local opening
        for _ = 1, 60 do
          opening = since(math.max(0, #spoken - 2))
          if opening:find("%u%u") then break end
          wait(1)
        end
        local rows = {}
        for _, item in ipairs(menu.items) do rows[#rows + 1] = tostring(type(item) == "table" and item[1] or item) end
        U.log("BOOT", "menu", tostring(menu.kind), "rows on screen:", table.concat(rows, " / "), "| heard:", opening)
        local first = rows[1] and rows[1]:upper() or ""
        if not opening:upper():find(first, 1, true) then
          finding("menu", "a menu opened in Oak's speech and its first row (" .. first .. ") was not read; heard: " .. opening)
        end
        if #rows > 2 and namings >= 1 then
          -- the rival's name: hear the list, take the second row
          local second = press("down", 25)
          U.log("BOOT", "names list, second row heard:", second)
          if second == "" then finding("menu", "moving down in the names list read nothing") end
        elseif #rows == 2 and first == "BOY" then
          local other = press("down", 25)
          if not other:find("GIRL", 1, true) then finding("menu", "moving down in the BOY or GIRL menu did not read GIRL; heard: " .. other) end
          local back = press("up", 25)
          if not back:find("BOY", 1, true) then finding("menu", "moving up in the BOY or GIRL menu did not read BOY; heard: " .. back) end
        end
        L.tap("a", 20)
      else
        -- a page of the guide or of the speech: wait for its words, then A
        local m = mark()
        L.tap("a", 14)
        if since(m) == "" then wait(10) end
      end
    end
    function handlers.naming(top)
      note("naming")
      if namings >= 1 then wait(1) return end
      W.typeName(top, wantName)
      namings = namings + 1
    end
    for _ = 1, 30000 do
      if game.phase == "field" then break end
      local k, top = kind()
      if k and handlers[k] then handlers[k](top)
      elseif k == "choice" or k == "message" then L.tap("a", 10)
      elseif k then
        if not seen[k] then seen[k] = true U.log("NOTE", "a boot screen with no handler in the driver:", k) end
        L.tap("a", 10)
      else wait(1) end
    end
    if game.phase ~= "field" then
      return false, "still in the boot screens after " .. (W.frame() - started) .. " frames, on " .. tostring(kind())
    end
    advance({ calm = 30, limit = 1500 })
    local session = L.session()
    U.log("BOOT", "in the field at", L.where(), "player name", playerName(), "rival", tostring(session and session.rivalName),
      "boy", tostring(W.isBoy()), "continued", tostring(W.continued()))
    if not W.continued() then
      if playerName():upper() ~= wantName then finding("naming", "the name in the save is " .. playerName() .. ", typed " .. wantName) end
      if not W.isBoy() then finding("menu", "BOY was read when A was pressed and the player is a girl") end
    end
    return true, L.where()
  end)

  -- ------------------------------------------------------------ the region's map
  local TOWN_LABEL = { VIRIDIAN_CITY = "Viridian City", PEWTER_CITY = "Pewter City" }
  local function edges(map)
    if map == "PLAYERS_HOUSE_2F" then return { PLAYERS_HOUSE_1F = warp("House 1F") }
    elseif map == "PLAYERS_HOUSE_1F" then return { PALLET_TOWN = exitTo("Pallet Town"), PLAYERS_HOUSE_2F = warp("House 2F") }
    elseif map == "PALLET_TOWN" then
      return { ROUTE_1 = conn("Route 1"), OAKS_LAB = warp("Oak's Lab"), PLAYERS_HOUSE_1F = warp("'s House 1F") }
    elseif map == "OAKS_LAB" then return { PALLET_TOWN = exitTo("Pallet Town") }
    elseif map == "ROUTE_1" then return { PALLET_TOWN = conn("Pallet Town"), VIRIDIAN_CITY = conn("Viridian City") }
    elseif map == "VIRIDIAN_CITY" then
      return { ROUTE_1 = conn("Route 1"), ROUTE_2 = conn("Route 2"), VIRIDIAN_CITY_MART = warp("Viridian City Mart"),
        VIRIDIAN_CITY_POKEMON_CENTER_1F = warp("Center 1F") }
    elseif map == "VIRIDIAN_CITY_MART" then return { VIRIDIAN_CITY = exitTo("Viridian City") }
    elseif map == "ROUTE_2" then
      -- the route is in two halves joined by the forest: the connection is chosen and
      -- the layer is left to find the way through
      return { VIRIDIAN_CITY = conn("Viridian City"), PEWTER_CITY = conn("Pewter City") }
    elseif map == "ROUTE_2_VIRIDIAN_FOREST_SOUTH_ENTRANCE" then return { PEWTER_CITY = warp("Viridian Forest"), VIRIDIAN_CITY = exitTo("Route 2") }
    elseif map == "VIRIDIAN_FOREST" then return { PEWTER_CITY = warp("North Entrance"), VIRIDIAN_CITY = warp("South Entrance") }
    elseif map == "ROUTE_2_VIRIDIAN_FOREST_NORTH_ENTRANCE" then return { PEWTER_CITY = exitTo("Route 2"), VIRIDIAN_CITY = warp("Viridian Forest") }
    elseif map == "PEWTER_CITY" then
      return { ROUTE_2 = conn("Route 2"), PEWTER_CITY_GYM = warp("Pewter City Gym"), PEWTER_CITY_POKEMON_CENTER_1F = warp("Center 1F") }
    elseif map == "PEWTER_CITY_GYM" then return { PEWTER_CITY = exitTo("Pewter City") }
    end
    local town = map:match("^(.+)_POKEMON_CENTER_1F$")
    if town and TOWN_LABEL[town] then return { [town] = exitTo(TOWN_LABEL[town]) } end
    return {}
  end
  W.setWorld(edges, { VIRIDIAN_CITY = true, PEWTER_CITY = true }, TOWN_LABEL)

  -- Downstairs and out of the house.
  stage("bedroom", function() return not mapName():find("PLAYERS_HOUSE") end, function()
    local ok, why = travel("PALLET_TOWN")
    return ok, ok and L.where() or why
  end)

  -- North towards Route 1: Oak stops the player at the grass and leads the way to his lab.
  stage("oak", function() return v("VAR_MAP_SCENE_PALLET_TOWN_OAK") >= 1 end, function()
    travel("ROUTE_1", { untilFn = function() return onMap("OAKS_LAB") or v("VAR_MAP_SCENE_PALLET_TOWN_OAK") >= 1 end })
    advance({ calm = 90, limit = 8000 })
    return onMap("OAKS_LAB"), L.where()
  end)

  -- The three Poké Balls on Oak's table: each is asked about by pressing A at it, and
  -- NO is answered until the wanted one is named.
  stage("starter", function() return #party() >= 1 end, function()
    visit()
    local want = (os.getenv("WALK_STARTER") or "BULBASAUR"):upper()
    local tried = {}
    -- where a list line's item is: the player's cell and "2 up 1 left"
    local function cellOf(text)
      local _, x, y = L.pos()
      for count, way in text:gmatch("(%d+) (%l+)") do
        count = tonumber(count)
        if way == "up" then y = y - count elseif way == "down" then y = y + count
        elseif way == "left" then x = x - count elseif way == "right" then x = x + count end
      end
      return x .. "," .. y
    end
    for attempt = 1, 4 do
      if #party() >= 1 then break end
      local target
      local ok, said = talkTo("objects", function(text)
        if not text:find("Ball") then return false end
        local cell = cellOf(text)
        if tried[cell] then return false end
        target = cell
        return true
      end, { what = "a Poké Ball on Oak's table", policy = function(question)
        local q = question:upper()
        if q:find("NICKNAME", 1, true) then return "b" end
        if q:find(want, 1, true) then return "a" end
        if q:find("BULBASAUR", 1, true) or q:find("CHARMANDER", 1, true) or q:find("SQUIRTLE", 1, true) then return "b" end
        return "a"
      end })
      if target then tried[target] = true end
      U.log("STARTER", "attempt", attempt, "ball at", tostring(target), tostring(ok), tostring(said):sub(-260))
      advance({ calm = 60, limit = 4000 })
    end
    local mon = party()[1]
    if mon and not tostring(mon.species):upper():find(want, 1, true) and not tostring(mon.nickname):upper():find(want, 1, true) then
      U.log("NOTE", "the starter is", tostring(mon.nickname or mon.species), "wanted", want)
    end
    return #party() >= 1, partyLine()
  end)

  local labScene = "VAR_MAP_SCENE_PALLET_TOWN_PROFESSOR_OAKS_LAB"

  -- Towards the door: the rival wants a battle first.  Losing it is allowed by the game.
  stage("rival_battle", function() return v(labScene) >= 3 end, function()
    local before = v(labScene)
    go("warps", "^Pallet Town:", { untilFn = function() return W.battleOn() end })
    advance({ calm = 120, limit = 30000 })
    U.log("RIVAL", "lab scene", before, "->", v(labScene), "at", L.where(), partyLine())
    return v(labScene) > before, L.where() .. " " .. partyLine()
  end)

  -- Route 1 to Viridian City.
  stage("viridian", function() return flag("FLAG_WORLD_MAP_VIRIDIAN_CITY") end, function()
    local ok, why = travel("VIRIDIAN_CITY")
    if not ok then return false, tostring(why) end
    visit()
    if W.weak(0.95) then W.healHere() end
    return true, L.where() .. " " .. partyLine()
  end)

  -- The Mart: the clerk calls the player over and hands Oak's Parcel across.
  stage("parcel", function() return v("VAR_MAP_SCENE_VIRIDIAN_CITY_MART") >= 1 end, function()
    local ok, why = travel("VIRIDIAN_CITY_MART")
    if not ok then return false, tostring(why) end
    advance({ calm = 90, limit = 6000 })
    visit()
    return true, L.where()
  end)

  -- Back to the lab with the parcel: the Pokédex.
  stage("pokedex", function() return flag("FLAG_SYS_POKEDEX_GET") end, function()
    local ok, why = travel("OAKS_LAB")
    if not ok then return false, tostring(why) end
    advance({ calm = 60 })
    if not flag("FLAG_SYS_POKEDEX_GET") then
      local talked, text, outcome = talkTo("npcs", "Oak", { calm = 120, limit = 20000 })
      U.log("DEX", "Oak:", tostring(talked), tostring(outcome), tostring(text):sub(-200))
      advance({ calm = 120, limit = 20000 })
    end
    return true, L.where()
  end)

  -- Viridian Forest to Pewter City, after some wild battles on Route 1.
  stage("pewter", function() return flag("FLAG_WORLD_MAP_PEWTER_CITY") end, function()
    local trained, whyNot = W.trainTo(9, "VIRIDIAN_CITY", "PALLET_TOWN", 6)
    if not trained then U.log("TRAIN", "stopped:", tostring(whyNot), partyLine()) end
    local ok, why = travel("VIRIDIAN_CITY")
    if not ok then return false, tostring(why) end
    if W.weak(0.95) then W.healHere() end
    ok, why = travel("PEWTER_CITY", { max = 60 })
    if not ok then return false, tostring(why) end
    visit()
    return true, L.where() .. " " .. partyLine()
  end)

  -- Pewter Gym: Brock.
  stage("brock", function() return flag("FLAG_BADGE01_GET") end, function()
    local detail = ""
    for attempt = 1, 3 do
      local ok, why = travel("PEWTER_CITY")
      if not ok then return false, tostring(why) end
      local trained = W.trainTo(13, "ROUTE_2", "PEWTER_CITY", 8)
      if not trained then U.log("TRAIN", "below level 13:", partyLine()) end
      ok, why = travel("PEWTER_CITY")
      if not ok then return false, tostring(why) end
      if W.weak(0.95) then W.healHere() end
      ok, why = travel("PEWTER_CITY_GYM")
      if not ok then return false, tostring(why) end
      visit()
      local talked, text, outcome = talkTo("npcs", "Brock", { calm = 150, limit = 60000 })
      detail = ("attempt %d: %s %s"):format(attempt, tostring(outcome), tostring(text):sub(-160))
      U.log("GYM", "Brock:", tostring(talked), detail)
      advance({ calm = 150, limit = 20000 })
      if flag("FLAG_BADGE01_GET") then break end
      if outcome == "missing" then return false, "Brock is not in the NPC list" end
    end
    return true, L.where() .. " " .. partyLine() .. " " .. detail
  end)
end
