-- Walking by hand on spoken directions alone: the test player presses K (spoken
-- directions to the selected item), listens, presses the direction it was told and
-- listens again, as a blind player does with auto-walk off. Nothing is read from the
-- route but the words that were spoken. Shared by the three generations' harnesses.
--
-- The harness table H gives: game, U, nav(), heard() (spoken text since the last call,
-- utterances joined by " | "), free(), pos() -> map, x, y, tap(button, frames),
-- settle(limit) (waits for the free world, pressing A through text and battles), and
-- optionally fieldMove(move, direction) -> true when the harness used the move the way
-- a player does in that game, and boulders() -> "x,y x,y".
local M = {}

local DIRS = { up = true, down = true, left = true, right = true }
local ALIAS = { north = "up", south = "down", west = "left", east = "right" }

-- The last direction a spoken line asks for, with how to do it.
-- Returns kind, direction, count, move.
function M.parse(line)
  local count, dir = line:match("^(%d+) (%a+)$")
  if count and DIRS[dir] then return "walk", dir, tonumber(count) end
  dir = line:match("^Jump ledge (%a+)") or line:match("^Jump (%a+)")
  if dir and DIRS[dir] then return "once", dir, 1 end
  dir = line:match("^Move (%a+) ")
  if dir and DIRS[dir] then return "once", dir, 1 end
  dir = line:match("^Exit water (%a+)$")
  if dir and DIRS[dir] then return "once", dir, 1 end
  local move
  move, dir = line:match("^Use ([%a ]-) facing (%a+)")
  if move and DIRS[dir] then return "move", dir, line:find("then move", 1, true) and 1 or 0, move end
  dir = line:match("^Continue (%a+) to ")
  dir = ALIAS[dir] or dir
  if dir and DIRS[dir] then return "leave", dir, 1 end
  dir = line:match("^Pick up .- facing (%a+)")
  if dir and DIRS[dir] then return "pick", dir, 0 end
  dir = line:match("^Face (%a+) and press A")
  if dir and DIRS[dir] then return "press", dir, 0 end
  dir = line:match("^Face (%a+) and ")
  if dir and DIRS[dir] then return "face", dir, 0 end
  dir = line:match("[Pp]ush[^;]- (%a+)$") or line:match("[Pp]ush (%a+)")
  if dir and DIRS[dir] then return "push", dir, 1 end
  if line:match("^Step off and back on") then return "offon" end
  if line:match("^Ride the ") then return "refused" end
  return nil
end

function M.new(H)
  local U, game = H.U, H.game
  local F = { log = function(...) U.log(...) end }

  local function key()
    local m, x, y = H.pos()
    return tostring(m) .. ":" .. tostring(x) .. "," .. tostring(y)
  end
  F.key = key

  -- One step: a press as short as the game takes for a step, so the player never
  -- walks on past the cell (a held key starts the next step as this one ends). A first
  -- press may only turn the player, so it is pressed again; the third try is longer,
  -- for a boulder that needs leaning on. Then the game finishes the move (a slide, a
  -- ledge, a warp, a battle, text). True when the cell changed.
  function F.step(dir, lean)
    local before = key()
    for attempt = 1, 3 do
      local frames = (H.stepFrames or 1) * (attempt == 3 and (lean or 12) or 1)
      for i = 1, frames do
        if i == 1 then game.input.pressQueue[#game.input.pressQueue + 1] = dir end
        game.input.state[dir] = true
        U.wait(1)
        if key() ~= before then break end
      end
      game.input.state[dir] = false
      U.wait(3)
      H.settle(900)
      if key() ~= before then
        if os.getenv("MANUAL_TRACE") then U.log("STEP", dir, before, "->", key()) end
        return true
      end
    end
    if os.getenv("MANUAL_TRACE") then U.log("STEP", dir, before, "-> did not move") end
    return false
  end

  -- Where the pushable boulders stand, as the coordinator sees them.
  function F.boulderKey()
    local nav = H.nav()
    local world = nav:worldForCommand()
    if not world then return "busy" end
    local out = {}
    for _, entity in ipairs(world.entities or world.npcs or {}) do
      local ok, pushable = pcall(nav.isPushableEntity, nav, entity)
      if ok and pushable then out[#out + 1] = tostring(entity.cellX) .. "," .. tostring(entity.cellY) .. (entity.moving and "m" or "") end
    end
    return table.concat(out, " ")
  end

  -- One push: lean on the boulder only until it (or the player) moves, so a held key
  -- never pushes it a second cell.
  function F.pushOnce(dir)
    local before, boulders = key(), F.boulderKey()
    for i = 1, 60 do
      if i == 1 then game.input.pressQueue[#game.input.pressQueue + 1] = dir end
      game.input.state[dir] = true
      U.wait(1)
      if key() ~= before or F.boulderKey() ~= boulders then break end
    end
    game.input.state[dir] = false
    U.wait(3)
    H.settle(900)
    return key() ~= before or F.boulderKey() ~= boulders
  end

  -- Turn to face a direction without leaving the cell where the game allows it: a short
  -- tap turns in Gen 2 and 3; in Gen 1 a tap into something solid turns too.
  function F.face(dir)
    local before = key()
    game.input.pressQueue[#game.input.pressQueue + 1] = dir
    game.input.state[dir] = true
    U.wait(2)
    game.input.state[dir] = false
    H.settle(300)
    return key() == before
  end

  -- Splits what was heard into lines a player would act on.
  local function lines(text)
    local out = {}
    for utterance in (text .. " | "):gmatch("(.-) | ") do
      -- (abbreviations in names are not sentence ends: "Silph Co. 9F", "Mt. Moon")
      for _, short in ipairs({ "Co", "Mt", "Rt", "St", "Mr", "Dr", "S", "No" }) do
        utterance = utterance:gsub("(%f[%a]" .. short .. ")%. ", "%1.\1")
      end
      for part in (utterance .. ". "):gmatch("(.-)%. ") do
        part = part:gsub("\1", " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%.$", "")
        if part ~= "" then out[#out + 1] = part end
      end
    end
    return out
  end

  -- Follows spoken directions to the selected item. Returns a result table:
  -- arrived (the game said so), reason (last words when it did not), steps, heard (all
  -- lines in order), restarts (times K was pressed again for fresh words), map change.
  function F.follow(item, filter, opts)
    opts = opts or {}
    local nav = H.nav()
    nav.browseFilter, nav.browseSelectionId = filter or "all", item.id
    local startKey, startMap = key(), (H.pos())
    -- nothing left running from an earlier walk (K would only stop it)
    pcall(nav.stopNavigation, nav, false)
    U.wait(2)
    H.heard()
    nav:handleCommand("describe_route_to_selected_item")
    local res = { steps = 0, heard = {}, restarts = 0, fieldMoves = 0, pushes = 0 }
    -- the verdict comes from the game's own arrival event, since the closing words for a
    -- person are an instruction ("Face up and interact") with no "Arrived" in them
    local emit = nav.emitSemantic
    nav.emitSemantic = function(coordinator, name, payload)
      if name == "navigation.arrived" then res.arrivedEvent = true end
      if os.getenv("MANUAL_TRACE") and tostring(name):find("^navigation%.") then
        U.log("EVENT", name, type(payload) == "table" and tostring(payload.text or payload.reason or payload.action or "") or "")
      end
      return emit(coordinator, name, payload)
    end
    local current -- { kind, dir, left, move, line }
    local quiet = 0
    for _ = 1, opts.rounds or tonumber(os.getenv("MANUAL_ROUNDS") or "") or 900 do
      -- listen
      local text = ""
      for _ = 1, 90 do
        text = H.heard()
        if text ~= "" then break end
        if not H.free() then H.settle(900) else U.wait(1) end
        if current and current.left > 0 then break end
        if not nav.activeNavigation and not nav.pendingRoute and not nav.guidedRemote then
          -- over: the closing words may come a few frames after
          U.wait(6)
          text = H.heard()
          break
        end
      end
      local arrivedNow
      for _, line in ipairs(lines(text)) do
        res.heard[#res.heard + 1] = line
        if os.getenv("MANUAL_TRACE") then U.log("HEARD", key(), line) end
        if line:find("Arrived", 1, true) or line == "Already there" then arrivedNow = true end
        -- beside the target from the start: the words are the closing hint alone
        if res.steps == 0 and line:find("^Face %a+ and interact") then arrivedNow = true end
        local kind, dir, count, move = M.parse(line)
        if kind then current = { kind = kind, dir = dir, left = count or 0, move = move, line = line, fresh = true } end
        if kind == "offon" then current.left = 1 end
        if kind == "face" or kind == "leave" then res.last = line end
      end
      local active = nav.activeNavigation ~= nil or nav.pendingRoute ~= nil or nav.guidedRemote ~= nil
      if (arrivedNow or res.arrivedEvent) and not active then res.arrived = true end
      if (H.pos()) ~= startMap then res.mapChanged = true end
      if res.arrived or (res.mapChanged and (not active or item.type == "warp" or item.type == "connection")) then
        -- the closing instruction, done as spoken
        if current and current.fresh and current.kind == "face" then
          F.face(current.dir)
          if opts.interact then H.tap("a", 8) H.settle(1200) end
        elseif current and current.fresh and current.kind == "leave" and not res.mapChanged then
          F.step(current.dir)
          if (H.pos()) ~= startMap then res.mapChanged = true end
        end
        break
      end
      if not active and not (current and current.fresh) then
        res.reason = res.heard[#res.heard] or "silence"
        break
      end
      if current and current.fresh and current.kind == "refused" then
        res.reason = current.line
        break
      end
      -- act on the current words
      if current and (current.fresh or current.left > 0) then
        current.fresh = false
        quiet = 0
        local c = current
        if c.kind == "walk" then
          c.left = c.left - 1
          if F.step(c.dir) then res.steps = res.steps + 1 else c.left = 0 end
        elseif c.kind == "once" then
          c.left = 0
          if F.step(c.dir) then res.steps = res.steps + 1 end
        elseif c.kind == "leave" then
          c.left = 0
          F.step(c.dir)
        elseif c.kind == "move" then
          res.fieldMoves = res.fieldMoves + 1
          local used = H.fieldMove and H.fieldMove(c.move, c.dir)
          if not used then res.reason = "could not do: " .. c.line break end
          if c.left > 0 then F.step(c.dir) end
          c.left = 0
        elseif c.kind == "push" then
          c.left = 0
          res.pushes = res.pushes + 1
          if H.push then H.push(c.dir, c.line) else F.pushOnce(c.dir) end
        elseif c.kind == "offon" then
          c.left = 0
          local back = { up = "down", down = "up", left = "right", right = "left" }
          for _, d in ipairs({ "down", "up", "left", "right" }) do
            if F.step(d) then F.step(back[d]) break end
          end
        elseif c.kind == "press" then
          c.left = 0
          res.presses = (res.presses or 0) + 1
          res.arrivedEvent = nil -- arriving at a switch is not arriving at the target
          F.face(c.dir)
          H.tap("a", 8)
          U.wait(6)
          H.settle(1500)
        elseif c.kind == "pick" then
          -- an item ball in the way: take it, then step where it lay
          c.left = 0
          F.face(c.dir)
          H.tap("a", 8)
          U.wait(6)
          H.settle(1500)
          F.step(c.dir)
        elseif c.kind == "face" then
          c.left = 0
          F.face(c.dir)
          if opts.interact then H.tap("a", 8) H.settle(1200) end
        end
      else
        -- nothing new was said and the count ran out: ask again, as a player would
        quiet = quiet + 1
        if quiet >= 2 then
          if res.restarts >= (opts.restarts or 40) then res.reason = "no new words after asking again" break end
          res.restarts = res.restarts + 1
          quiet = 0
          if os.getenv("MANUAL_TRACE") and res.restarts <= 2 then
            local n = nav.activeNavigation
            U.log("STATE", "active", tostring(n ~= nil), "pending", tostring(nav.pendingRoute ~= nil),
              "journey", tostring(n and n.journey), "awaiting", tostring(n and n.awaitingMap),
              "legFinal", tostring(n and n.currentLegFinal), "puzzle", tostring(n and n.puzzle and n.puzzle.kind),
              "goal", n and n.goals and n.goals[1] and (n.goals[1].x .. "," .. n.goals[1].y) or "-",
              "key", tostring(n and n.lastDirectiveKey), "selection", tostring(nav.browseSelectionId))
          end
          if nav.activeNavigation then nav:handleCommand("describe_route_to_selected_item") U.wait(3) H.heard() end
          nav:handleCommand("describe_route_to_selected_item")
        end
      end
    end
    pcall(nav.stopNavigation, nav, false)
    U.wait(3)
    nav.emitSemantic = emit
    H.heard()
    res.moved = key() ~= startKey
    res.at = key()
    if not res.arrived and not res.mapChanged and not res.reason then res.reason = "gave up after too many rounds" end
    return res
  end

  function F.summary(res)
    local tail = {}
    for i = math.max(1, #res.heard - 5), #res.heard do tail[#tail + 1] = res.heard[i] end
    return (res.arrived and "ARRIVED" or res.mapChanged and "LEFT MAP" or "NOT ARRIVED")
      .. " steps=" .. res.steps .. " asked again=" .. res.restarts .. " field moves=" .. res.fieldMoves
      .. " pushes=" .. res.pushes .. " presses=" .. (res.presses or 0) .. " at " .. tostring(res.at)
      .. (res.reason and (" reason: " .. res.reason) or "") .. " heard: " .. table.concat(tail, " / ")
  end

  -- A floor of holes or pressure switches by its list hints alone: pick the boulder whose
  -- entry says "next push", ask for directions to it, walk them, push the way the entry
  -- says, and look at the list again.  Returns pushes and the list's hole and switch
  -- lines at the end.
  function F.solveByHints(limit)
    local pushes, fails = 0, 0
    for _ = 1, limit or 80 do
      local target
      for _, item in ipairs(H.items("objects")) do
        local text = tostring(item.description or "") .. " " .. tostring(item.stateText or "")
        if tostring(item.label):find("^Boulder") and text:find("next push", 1, true) then target = item break end
      end
      if not target then break end
      local dir = target.requiredFacing or tostring(target.description):match("next push (%a+)")
      local res = F.follow(target, "objects", {})
      if os.getenv("MANUAL_TRACE") then U.log("HINT", tostring(target.description), "=>", F.summary(res)) end
      if res.pushes > 0 then
        -- the directions ended in the push itself and it was made
        pushes = pushes + res.pushes
        fails = 0
      elseif not res.arrived then
        fails = fails + 1
        if fails >= 3 then break end
      elseif dir then
        fails = 0
        if H.push then H.push(dir, "Use Strength") else F.pushOnce(dir) end
        pushes = pushes + 1
        H.settle(900)
      end
    end
    local left = {}
    for _, item in ipairs(H.items("objects")) do
      local label = tostring(item.label)
      if label:find("^Hole") or label:find("Pressure Switch") or label:find("Boulder Drop") then
        left[#left + 1] = tostring(item.description or label)
      end
    end
    return pushes, table.concat(left, " ; ")
  end

  -- Runs a list of cases { name, map, start, filter, label pattern, setup } in one mode
  -- ("auto" or "manual"). The harness adds teleport(map, x, y), items(filter),
  -- startCell(map, start) -> x, y and autoWalk(item, filter) -> outcome text.
  function F.runCases(cases, mode)
    local only = os.getenv("CASES")
    local tally = { 0, 0 }
    local function describe(filter, pattern)
      local out = {}
      for _, item in ipairs(H.items(filter)) do
        local d = tostring(item.description or item.label)
        if not pattern or d:find(pattern) then out[#out + 1] = d end
      end
      return table.concat(out, " ; ")
    end
    for _, c in ipairs(cases) do
      if not only or (" " .. only .. " "):find(" " .. c[1] .. " ", 1, true) then
        local ok, err = pcall(function()
          if c[6] then c[6]() end
          local x, y = H.startCell(c[2], c[3])
          H.teleport(c[2], x, y)
          if c[6] then c[6]() end
          if c[4] == "hints" then
            if mode == "auto" then return end
            local pushes, left = F.solveByHints()
            tally[1] = tally[1] + 1
            local done = not left:find("empty", 1, true) and not left:find("not pressed", 1, true)
            if done then tally[2] = tally[2] + 1 end
            U.log("RESULT", c[1], "hints", done and "ok" or "NOT", "pushes", pushes, "at", key(), "| now:", left:sub(1, 600))
            return
          end
          local item
          for _, candidate in ipairs(H.items(c[4])) do
            if tostring(candidate.label):find(c[5]) then item = candidate break end
          end
          if not item then U.log("RESULT", c[1], mode, "NO TARGET", c[5], "at", key(), "| list:", describe(c[4]):sub(1, 500)) return end
          local outcome
          if mode == "auto" then outcome = H.autoWalk(item, c[4])
          else outcome = F.summary(F.follow(item, c[4], {})) end
          tally[1] = tally[1] + 1
          -- leaving the map is the end only for a way out; for anything else it is a
          -- fall or a wrong turn
          local good = outcome:find("^ARRIVED") or (outcome:find("^LEFT MAP") and (item.type == "warp" or item.type == "connection" or item.type == "area"))
          if good then tally[2] = tally[2] + 1 end
          U.log("RESULT", c[1], mode, good and "ok" or "NOT", "from", c[2] .. ":" .. x .. "," .. y, "to", tostring(item.description or item.label), "=>", outcome)
          if not good then
            U.log("RESULT", c[1], mode, "hints:", describe("objects", "[Pp]ush"):sub(1, 400), "| switches:", describe("all", "[Ss]witch"):sub(1, 300))
          end
        end)
        if not ok then U.log("FAIL", c[1], tostring(err)) end
      end
    end
    U.log("RESULT", "TOTAL", mode, tally[2] .. " of " .. tally[1])
  end

  return F
end

return M
