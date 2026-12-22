-- Spoken directions through a puzzle (decision 81; decision 41: "manuals should be able
-- to do it as well, if they have the proper guidance").  When the selected target has
-- no route, guided navigation (K) used to stop at "Cannot reach yet" or "use auto walk"
-- wherever auto-walk would have pushed boulders or tried switches.  Here the same plans
-- auto-walk uses become a detour for the player to walk: the directions lead to the next
-- pushing cell or switch, say what to do there, and go back to the target once the way
-- is open.  Nothing is pressed or moved for the player.  The plans are the
-- coordinator's own (boulderOpening, switchSigns, hiddenSwitchSigns), so nothing here
-- names a map.

local Guided = {}

local MAX_TRIES = 150
local CALM_FRAMES = 24

local iceStep, pollPush

local DIRECTION = { ["0,-1"] = "up", ["0,1"] = "down", ["-1,0"] = "left", ["1,0"] = "right" }

local function autoWalk() return require("src.access.nav.AutoWalk") end

-- The floor as a switch can change it: SwitchWalk's own measure.
local function floorState(nav, map)
  local parts = {}
  if type(nav.switchFloorExtra) == "function" then parts[1] = tostring(nav:switchFloorExtra(map)) end
  local read = map.cellCollision or map.coll or map.cellTile
  if type(read) ~= "function" or not map.heightCells then return table.concat(parts) end
  for y = 0, map.heightCells - 1 do
    for x = 0, map.widthCells - 1 do parts[#parts + 1] = tostring(read(map, x, y)) end
  end
  return table.concat(parts, ",")
end

local function open(nav, goals)
  local ok, exists = pcall(autoWalk().routeExists, nav, goals)
  return ok and exists == true
end

-- A way to cells of this map through other floors or this floor's pads (Pokemon
-- Mansion's switch changes every floor; Mossdeep Gym's rooms are joined by pads).
local function openByJourney(nav, overworld, goals)
  if not nav.autoWalkJourneys or type(nav.currentMapIdOf) ~= "function" then return false end
  local ok, leg = pcall(nav.regionalNextLeg, nav,
    { targetMapId = nav:currentMapIdOf(overworld), targetGoals = goals })
  return ok and leg ~= nil and not leg.final
end

local function begin(navigation, kind)
  navigation.puzzle = {
    kind = kind,
    originalGoals = navigation.goals,
    originalTargetGoals = navigation.targetMapId == navigation.mapId and navigation.targetGoals or nil,
    originalAppendInstructions = navigation.appendInstructions,
    -- a leg of a journey (Mt. Ember's summit, by way of its caves): the detour opens
    -- the leg's way, and the journey goes on from there
    wasJourney = navigation.journey, wasLegFinal = navigation.currentLegFinal,
    tried = {}, uses = {}, failed = {}, edges = {}, tries = 0,
  }
  return navigation.puzzle
end

local function aim(navigation, goals, instruction, signature)
  local puzzle = navigation.puzzle
  if puzzle.actionSignature ~= signature then
    puzzle.actionSignature = signature
    navigation.lastDirectiveKey = nil
    -- new cells to reach: any journey toward the old ones is over
    navigation.journey, navigation.currentLegFinal = nil, nil
    navigation.goals = goals
  elseif not navigation.journey then
    -- (a leg of a journey toward these cells keeps its own goals: the pad it ends on)
    navigation.goals = goals
  end
  -- a target on this map may be reached through pads or other floors: that journey is
  -- planned to the detour's cells while it lasts
  if puzzle.originalTargetGoals ~= nil then navigation.targetGoals = goals end
  navigation.appendInstructions = function(parts)
    if instruction then parts[#parts + 1] = instruction end
  end
  return true
end

-- ------------------------------------------------------------------ boulders

-- The next push toward the target.  Planned again only once the player has stood on
-- the pushing cell (a push or a bump there is what changes the floor), since a plan is
-- a search and the directions refresh on every step.
local function boulderStep(nav, navigation, overworld)
  local puzzle = navigation.puzzle
  local player = overworld.player
  local plan = puzzle.plan
  local atStand = plan and player.cellX == plan.standX and player.cellY == plan.standY
  if not plan or atStand or puzzle.wasAtStand or puzzle.replan then
    local ok, reason, needs
    ok, plan, reason, needs = pcall(nav.boulderOpening, nav, overworld, puzzle.originalGoals)
    if not ok then plan, reason = nil, nil end
    puzzle.plan, puzzle.needs, puzzle.replan = plan, needs, nil
    if not plan then return false, reason end
    atStand = player.cellX == plan.standX and player.cellY == plan.standY
  end
  puzzle.wasAtStand = atStand
  local needs = tostring(puzzle.needs or "")
  local instruction = needs .. "push " .. tostring(plan.direction)
  if needs == "" then instruction = "Push " .. tostring(plan.direction) end
  return aim(navigation, { { x = plan.standX, y = plan.standY } }, instruction,
    table.concat({ "boulder", plan.standX, plan.standY, tostring(plan.direction) }, ":"))
end

-- ------------------------------------------------------------------ switches

local function signsOf(nav, overworld)
  local signs = type(nav.switchSigns) == "function" and nav:switchSigns(overworld) or {}
  if #signs > 0 then return signs, false end
  if type(nav.hiddenSwitchSigns) == "function" then
    local hidden = nav:hiddenSwitchSigns(overworld)
    if type(hidden) == "table" and #hidden > 0 then return hidden, true end
  end
  return {}, false
end

local function stateOf(nav, overworld, hidden)
  if hidden and type(nav.floorMarks) == "function" then return tostring(nav:floorMarks(overworld)) end
  return floorState(nav, overworld.map)
end

-- The switch to try next: the one a coordinator can work out (Mossdeep Gym), else one
-- not tried on the floor as it stands, the least used first (visible switches) or the
-- nearest to the last one that did something (hidden ones: the game hides the second
-- beside the first).
local function pickSign(nav, navigation, overworld, signs, hidden, state)
  local puzzle = navigation.puzzle
  local player = overworld.player
  local worked = not hidden and type(nav.rotatingSwitchPlan) == "function"
    and nav:rotatingSwitchPlan(overworld, puzzle.originalGoals) or nil
  puzzle.tried[state] = puzzle.tried[state] or {}
  local tried = puzzle.tried[state]
  local fromX = hidden and puzzle.anchor and puzzle.anchor.x or player.cellX
  local fromY = hidden and puzzle.anchor and puzzle.anchor.y or player.cellY
  local function reachable(sign)
    return open(nav, sign.goals) or (sign.step and openByJourney(nav, overworld, sign.goals))
  end
  local best, bestScore, again
  for pass = 1, 2 do
    for _, sign in ipairs(signs) do
      local standingOn = sign.step and sign.x == player.cellX and sign.y == player.cellY
      if worked then
        if sign.label == worked and standingOn then return { stepOff = true, x = sign.x, y = sign.y } end
        if sign.label == worked and not standingOn and reachable(sign) then return sign end
      elseif not tried[sign.label] and not standingOn and reachable(sign) then
        local failed = hidden and puzzle.anchorLabel and puzzle.failed[puzzle.anchorLabel]
        local score = hidden and ((failed and failed[sign.label] or 0) * 1000
            + math.abs(sign.x - fromX) + math.abs(sign.y - fromY))
          or ((puzzle.uses[sign.label] or 0) * 1000 + math.abs(sign.x - player.cellX) + math.abs(sign.y - player.cellY))
        if sign.label == puzzle.lastLabel and not hidden then
          again = again or sign -- straight back is the last thing to try
        elseif not best or score < bestScore then
          best, bestScore = sign, score
        end
      end
    end
    if best or again or worked then break end
    if not hidden then
      -- Every switch tried as the floor stands: the first switch toward a state seen
      -- before that still has one untried (SwitchWalk's knownWayOn), else none is left.
      local queue, seen, head = { { state = state } }, { [state] = true }, 1
      while queue[head] do
        local node = queue[head]
        head = head + 1
        for label, to in pairs(puzzle.edges[node.state] or {}) do
          if not seen[to] then
            seen[to] = true
            local first = node.first or label
            local open_ = false
            for _, sign in ipairs(signs) do
              if not (puzzle.tried[to] or {})[sign.label] then open_ = true end
            end
            if open_ then
              for _, sign in ipairs(signs) do
                if sign.label == first then return sign end
              end
            end
            queue[#queue + 1] = { state = to, first = first }
          end
        end
      end
      return nil
    end
    -- hidden ones can be rolled again: everything tried as the floor stands starts over
    puzzle.tried[state] = {}
    tried = puzzle.tried[state]
  end
  return best or again
end

local function switchStep(nav, navigation, overworld)
  local puzzle = navigation.puzzle
  local signs, hidden = signsOf(nav, overworld)
  if #signs == 0 then return false end
  if puzzle.tries >= MAX_TRIES then return false, "No switch found that opens the way" end
  local state = stateOf(nav, overworld, hidden)
  local player = overworld.player
  -- the switch the player was sent to and has now used: something happened at it (text
  -- came and went, or the floor changed)
  if puzzle.sign and puzzle.pressed then
    puzzle.tries = puzzle.tries + 1
    puzzle.uses[puzzle.sign.label] = (puzzle.uses[puzzle.sign.label] or 0) + 1
    if state ~= puzzle.signState and hidden then
      -- A press that changed the floor.  After one that opened something, the next
      -- change that does not open the way was a wrong guess that set the game back
      -- (Vermilion Gym): remembered against the first, so the same wrong neighbour is
      -- not the first choice every time the game picks that first one again.
      if puzzle.anchorLabel then
        local failed = puzzle.failed[puzzle.anchorLabel] or {}
        puzzle.failed[puzzle.anchorLabel] = failed
        failed[puzzle.sign.label] = (failed[puzzle.sign.label] or 0) + 1
        puzzle.anchorLabel = nil
      else
        puzzle.anchorLabel = puzzle.sign.label
      end
      puzzle.tried, puzzle.anchor = {}, { x = puzzle.sign.x, y = puzzle.sign.y }
    end
    puzzle.tried[puzzle.signState] = puzzle.tried[puzzle.signState] or {}
    puzzle.tried[puzzle.signState][puzzle.sign.label] = true
    puzzle.edges[puzzle.signState] = puzzle.edges[puzzle.signState] or {}
    puzzle.edges[puzzle.signState][puzzle.sign.label] = state
    if hidden then
      puzzle.tried[state] = puzzle.tried[state] or {}
      puzzle.tried[state][puzzle.sign.label] = true
    end
    puzzle.lastLabel, puzzle.sign, puzzle.pressed = puzzle.sign.label, nil, nil
  end
  local sign = puzzle.sign
  local kept = false
  if sign then
    -- still the one being walked to, if it is still there
    local present
    for _, candidate in ipairs(signs) do
      if candidate.label == sign.label then present = candidate end
    end
    sign, kept = present, present ~= nil
  end
  sign = sign or pickSign(nav, navigation, overworld, signs, hidden, state)
  if not sign then
    -- one on another floor of the area may (Pokemon Mansion: one flag, a switch on
    -- every floor): the directions go there, and on to the target once it is pressed
    if not hidden and type(nav.remoteSwitch) == "function" then
      local ok, remote = pcall(nav.remoteSwitch, nav, { mapId = navigation.targetMapId },
        puzzle.originalGoals, overworld)
      if ok and remote then return false, nil, remote end
    end
    return false, puzzle.tries > 0 and "No switch on this floor opens the way" or nil
  end
  if sign.stepOff then
    -- the floor switch to use next is the one underfoot: it fires on the step onto it
    local off = type(nav.stepOffCell) == "function" and nav:stepOffCell(overworld) or nil
    if not off then return false, "No switch on this floor opens the way" end
    puzzle.sign = nil
    return aim(navigation, { off }, "Then step back onto the switch",
      table.concat({ "offswitch", sign.x, sign.y, puzzle.tries }, ":"))
  end
  -- (the floor as it stood when the switch was chosen: a refresh on the step onto a
  -- floor switch comes after the floor has changed, and must not take that for the
  -- state the switch was tried in)
  puzzle.sign, puzzle.hidden = sign, hidden
  if not kept then puzzle.signState = state end
  local instruction
  if not sign.step then
    local facing
    for _, goal in ipairs(sign.goals) do
      if goal.x == player.cellX and goal.y == player.cellY then
        facing = DIRECTION[(sign.x - goal.x) .. "," .. (sign.y - goal.y)]
      end
    end
    instruction = facing and ("Face " .. facing .. " and press A") or "Press A facing it"
  end
  puzzle.atSign = false
  for _, goal in ipairs(sign.goals) do
    if goal.x == player.cellX and goal.y == player.cellY then puzzle.atSign = true end
  end
  return aim(navigation, sign.goals, instruction, "switch:" .. tostring(sign.label) .. ":" .. tostring(puzzle.tries))
end

-- ------------------------------------------------------------------ thin ice

-- Sootopolis Gym: every thin cell of a room stepped on once, in IceWalk's order, one
-- cell at a time.  False when the room is covered or the floor has no such plan.
function iceStep(nav, navigation, overworld)
  local puzzle = navigation.puzzle
  local player = overworld.player
  if not puzzle.ice then
    local ok, plan = pcall(require("src.access.nav.IceWalk").plan, nav, overworld)
    if not (ok and plan) then return false end
    puzzle.ice, puzzle.index, puzzle.entered = plan, 0, false
  end
  local plan = puzzle.ice
  if not puzzle.entered then
    if player.cellX == plan.entry.x and player.cellY == plan.entry.y then
      puzzle.entered = true
    else
      return aim(navigation, { plan.entry }, nil, "ice:entry")
    end
  end
  local target = plan.path[puzzle.index + 1]
  while target and player.cellX == target.x and player.cellY == target.y do
    puzzle.index = puzzle.index + 1
    target = plan.path[puzzle.index + 1]
  end
  if not target then
    puzzle.ice = nil
    return false
  end
  return aim(navigation, { { x = target.x, y = target.y } }, nil, "ice:" .. puzzle.index)
end

-- ------------------------------------------------------------------ another floor

-- Directions to cells of another map (or this one), as an Area journey is begun.
local function journeyTo(nav, overworld, spec, intro)
  local navigation = {
    mapId = nav:currentMapIdOf(overworld), goals = {}, announcedRequirements = {},
    targetMapId = spec.mapId, targetGoals = spec.goals,
    targetAppendInstructions = spec.append, targetType = spec.type,
    targetId = spec.id, targetLabel = spec.label, targetCategory = spec.category,
    pendingPuzzleIntro = intro,
  }
  local ok, leg = pcall(nav.regionalNextLeg, nav, navigation)
  if not (ok and leg) then return false end
  nav.activeNavigation = navigation
  if leg.final then
    navigation.goals = leg.goals or spec.goals
    navigation.appendInstructions = leg.appendInstructions or spec.append
    navigation.currentLegFinal = true
    nav:refreshActiveNavigation()
    return true
  end
  local started = nav:startRegionalLeg(navigation, leg)
  if started == false then
    nav.activeNavigation = nil
    return false
  end
  return true
end

-- Leaves the running directions for a walk to a switch on another floor.  The walk
-- starts on the next frame (Guided.poll): this is called from inside a route's answer.
local function goRemote(nav, navigation, overworld, remote)
  local puzzle = navigation.puzzle
  nav.guidedRemote = {
    remote = remote, phase = "start",
    resume = {
      mapId = navigation.targetMapId or nav:currentMapIdOf(overworld),
      goals = puzzle.originalGoals, append = puzzle.originalAppendInstructions,
      type = navigation.targetType, id = navigation.targetId,
      label = navigation.targetLabel, category = navigation.targetCategory,
    },
  }
  Guided.restore(navigation)
  nav.activeNavigation = nil
end

local function pollRemote(nav)
  local memo = nav.guidedRemote
  if nav.pendingRoute then return end
  local overworld = nav:worldForCommand()
  local remote = memo.remote
  if memo.phase == "start" then
    if not overworld then return end
    memo.phase = "toSwitch"
    local started = journeyTo(nav, overworld, {
      mapId = remote.mapId, goals = remote.goals, label = "the switch",
      append = function(parts, result)
        local goal = result and result.goal
        local facing = goal and DIRECTION[(remote.x - goal.x) .. "," .. (remote.y - goal.y)]
        parts[#parts + 1] = facing and ("Face " .. facing .. " and press A") or "Press A facing the switch"
      end,
    }, "No switch here opens the way. Going to a switch on another floor")
    if not started then
      nav.guidedRemote = nil
      nav:announceManual({ "No switch on this floor opens the way" })
    end
    memo.navigation = nav.activeNavigation
    return
  end
  -- the player asked for something else meanwhile
  if nav.activeNavigation and nav.activeNavigation ~= memo.navigation then
    nav.guidedRemote = nil
    return
  end
  if not overworld then
    if memo.arrived then memo.busy, memo.calm = true, 0 end
    return
  end
  local player = overworld.player
  local atSwitch = false
  if nav:currentMapIdOf(overworld) == remote.mapId then
    for _, goal in ipairs(remote.goals) do
      if goal.x == player.cellX and goal.y == player.cellY then atSwitch = true end
    end
  end
  if atSwitch then memo.arrived = true end
  if memo.arrived and not atSwitch and not memo.busy then
    -- walked away without pressing it
    nav.guidedRemote = nil
    return
  end
  if memo.busy then
    memo.calm = (memo.calm or 0) + 1
    if memo.calm < CALM_FRAMES then return end
    -- pressed: on to what was asked for
    nav.guidedRemote = nil
    nav.activeNavigation = nil
    if not journeyTo(nav, overworld, memo.resume, "The way is open") then
      nav:announceManual({ "Cannot reach " .. tostring(memo.resume.label or "it") .. " yet" })
    end
  end
end

-- ------------------------------------------------------------------ the detour

local INTRO = {
  ice = "Thin ice: every ice cell must be stepped on once. One cell at a time",
  boulders = "Boulders block the way. Walk to the pushing position",
  switch = "The way is closed. Walk to a switch to try",
  hidden = "The way is locked. Walk to the next place to search",
}

-- Called when the target has no route and no detour is running.  True when one began;
-- false and maybe a sentence saying why not.
function Guided.start(nav, navigation, overworld)
  if navigation.puzzle or nav.guidedRemote or nav.activeNavigation ~= navigation then return false end
  -- a detour that has just given up says why; it is not begun again from nothing
  if navigation.guidedReason then
    local reason = navigation.guidedReason
    navigation.guidedReason = nil
    return false, reason
  end
  if type(nav.thinIceBehavior) == "function" then
    begin(navigation, "ice")
    if iceStep(nav, navigation, overworld) then
      navigation.pendingPuzzleIntro = INTRO.ice
      return true
    end
    Guided.restore(navigation)
  end
  if type(nav.boulderOpening) == "function" then
    begin(navigation, "boulders")
    local ok, reason = boulderStep(nav, navigation, overworld)
    if ok then
      local needs = tostring(navigation.puzzle.needs or "")
      -- no Strength user or badge: nothing to walk to
      if needs ~= "" and not needs:find("party menu", 1, true) and not needs:find("Use Strength", 1, true) then
        Guided.restore(navigation)
        return false, "Boulders block the way. " .. needs:gsub(";%s*$", "")
      end
      navigation.pendingPuzzleIntro = INTRO.boulders
      return true
    end
    Guided.restore(navigation)
    if reason == "searching" then return false, "Boulders block the way. Still working out the pushes: ask again" end
  end
  begin(navigation, "switch")
  local ok, reason, remote = switchStep(nav, navigation, overworld)
  if ok then
    navigation.pendingPuzzleIntro = navigation.puzzle.hidden and INTRO.hidden or INTRO.switch
    return true
  end
  if remote then
    goRemote(nav, navigation, overworld, remote)
    return false
  end
  Guided.restore(navigation)
  return false, reason
end

function Guided.restore(navigation)
  local puzzle = navigation.puzzle
  if not puzzle then return end
  navigation.goals = puzzle.originalGoals
  if puzzle.originalTargetGoals ~= nil then navigation.targetGoals = puzzle.originalTargetGoals end
  navigation.appendInstructions = puzzle.originalAppendInstructions
  navigation.journey, navigation.currentLegFinal = puzzle.wasJourney, puzzle.wasLegFinal
  navigation.puzzle = nil
  navigation.pendingPuzzleIntro = nil
  navigation.lastDirectiveKey = nil
end

-- Called on every refresh while a detour of this module runs.  Goes back to the target
-- as soon as it has a route; otherwise aims at the next push or switch.  Returns true
-- while the detour goes on.
function Guided.update(nav, navigation, overworld)
  local puzzle = navigation.puzzle
  if not (puzzle and puzzle.kind) then return false end
  local changed = puzzle.kind == "boulders" and (puzzle.wasAtStand or puzzle.replan) or puzzle.pressed
  if puzzle.kind == "ice" then
    local okIce = iceStep(nav, navigation, overworld)
    if okIce then return true end
    changed = true -- the room is covered
  end
  if (changed or puzzle.checkOpen) and (open(nav, puzzle.originalGoals)
      or (puzzle.kind == "switch" and openByJourney(nav, overworld, puzzle.originalGoals))) then
    Guided.restore(navigation)
    navigation.pendingPuzzleIntro = "The way is open"
    return false
  end
  puzzle.checkOpen = nil
  local ok, reason
  if puzzle.kind == "boulders" then ok, reason = boulderStep(nav, navigation, overworld)
  elseif puzzle.kind == "ice" then
    ok = iceStep(nav, navigation, overworld) -- the next room
    if not ok then reason = "The ice left cannot be crossed in one go" end
  else
    local remote
    ok, reason, remote = switchStep(nav, navigation, overworld)
    if remote then
      goRemote(nav, navigation, overworld, remote)
      return false
    end
  end
  if not ok then
    Guided.restore(navigation)
    navigation.guidedReason = reason
    return false
  end
  return true
end

-- A push moves the boulder and leaves the player where they stand (Gen 3: no step, no
-- bump), so nothing refreshed the directions and the next push was never said.  While
-- the player stands on the pushing cell the cell ahead is watched: once the boulder
-- has left it and the game has settled, the directions go on.
local STEP = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
function pollPush(nav, puzzle)
  local plan = puzzle.plan
  local delta = plan and STEP[plan.direction]
  local overworld = delta and nav:worldForCommand()
  if not overworld then return end
  local player = overworld.player
  if player.cellX ~= plan.standX or player.cellY ~= plan.standY then
    puzzle.aheadFull, puzzle.pushCalm = nil, nil
    return
  end
  local x, y = plan.standX + delta[1], plan.standY + delta[2]
  local full = false
  for _, entity in ipairs(overworld.entities or overworld.npcs or {}) do
    if entity ~= player and entity.cellX == x and entity.cellY == y then full = true end
  end
  if full then
    puzzle.aheadFull, puzzle.pushCalm = true, nil
  elseif puzzle.aheadFull then
    puzzle.pushCalm = (puzzle.pushCalm or 0) + 1
    if puzzle.pushCalm >= CALM_FRAMES then -- (the boulder's own slide is over by then)
      puzzle.aheadFull, puzzle.pushCalm = nil, nil
      puzzle.wasAtStand = true
      return nav:refreshActiveNavigation()
    end
  end
end

-- Per frame.  A switch is pressed with A and the player does not move, so no step
-- refreshes the directions: when the game has been busy (the switch's text, its
-- question, the floor changing) and is free again, the directions go on by themselves.
function Guided.poll(nav)
  if nav.guidedRemote then return pollRemote(nav) end
  local navigation = nav.activeNavigation
  local puzzle = navigation and navigation.puzzle
  if puzzle and puzzle.kind == "boulders" and not nav.pendingRoute then return pollPush(nav, puzzle) end
  if not (puzzle and puzzle.kind == "switch") or nav.pendingRoute then return end
  local overworld = nav:worldForCommand()
  if not overworld then
    if puzzle.atSign or (puzzle.sign and puzzle.sign.step) then puzzle.busy, puzzle.calm = true, 0 end
    return
  end
  if puzzle.busy then
    -- a switch's script frees the world for a frame between its text boxes: wait
    -- until it has stayed free
    puzzle.calm = (puzzle.calm or 0) + 1
    if puzzle.calm < CALM_FRAMES then return end
    puzzle.busy = nil
    local sign = puzzle.sign
    if sign and sign.step then
      -- a floor switch counts only when the player stands on it or the floor changed: a
      -- battle on the way to it was counted as the press, and the directions ended with
      -- "No switch on this floor opens the way" one step short (Trick House Puzzle 2 in
      -- Ruby and Sapphire, where a trainer stands beside the first switch)
      local player = overworld.player
      if (player.cellX == sign.x and player.cellY == sign.y)
         or stateOf(nav, overworld, puzzle.hidden) ~= puzzle.signState then
        puzzle.pressed = true
      end
    elseif sign then
      puzzle.pressed = true
    end
    return nav:refreshActiveNavigation()
  end
  -- a floor switch stepped on with no text at all: the floor itself says so
  -- (counted once the floor has settled: Trick House's doors open over several frames,
  -- and the other switches were looked for while the way to them was still shut)
  if puzzle.sign and puzzle.sign.step and stateOf(nav, overworld, puzzle.hidden) ~= puzzle.signState then
    puzzle.busy, puzzle.calm = true, 0
  end
end

return Guided
