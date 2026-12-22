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

local function begin(navigation, kind)
  navigation.puzzle = {
    kind = kind,
    originalGoals = navigation.goals,
    originalAppendInstructions = navigation.appendInstructions,
    tried = {}, uses = {}, failed = {}, tries = 0,
  }
  return navigation.puzzle
end

local function aim(navigation, goals, instruction, signature)
  local puzzle = navigation.puzzle
  if puzzle.actionSignature ~= signature then
    puzzle.actionSignature = signature
    navigation.lastDirectiveKey = nil
  end
  navigation.goals = goals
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
  local best, bestScore, again
  for pass = 1, 2 do
    for _, sign in ipairs(signs) do
      local standingOn = sign.step and sign.x == player.cellX and sign.y == player.cellY
      if worked then
        if sign.label == worked and not standingOn and open(nav, sign.goals) then return sign end
      elseif not tried[sign.label] and not standingOn and open(nav, sign.goals) then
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
    -- everything tried as the floor stands: start over on it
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
    if hidden then
      puzzle.tried[state] = puzzle.tried[state] or {}
      puzzle.tried[state][puzzle.sign.label] = true
    end
    puzzle.lastLabel, puzzle.sign, puzzle.pressed = puzzle.sign.label, nil, nil
  end
  local sign = puzzle.sign
  if sign then
    -- still the one being walked to, if it is still there
    local present
    for _, candidate in ipairs(signs) do
      if candidate.label == sign.label then present = candidate end
    end
    sign = present
  end
  sign = sign or pickSign(nav, navigation, overworld, signs, hidden, state)
  if not sign then return false end
  puzzle.sign, puzzle.signState, puzzle.hidden = sign, state, hidden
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

-- ------------------------------------------------------------------ the detour

local INTRO = {
  boulders = "Boulders block the way. Walk to the pushing position",
  switch = "The way is closed. Walk to a switch to try",
  hidden = "The way is locked. Walk to the next place to search",
}

-- Called when the target has no route and no detour is running.  True when one began;
-- false and maybe a sentence saying why not.
function Guided.start(nav, navigation, overworld)
  if navigation.puzzle then return false end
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
  local ok, reason = switchStep(nav, navigation, overworld)
  if ok then
    navigation.pendingPuzzleIntro = navigation.puzzle.hidden and INTRO.hidden or INTRO.switch
    return true
  end
  Guided.restore(navigation)
  return false, reason
end

function Guided.restore(navigation)
  local puzzle = navigation.puzzle
  if not puzzle then return end
  navigation.goals = puzzle.originalGoals
  navigation.appendInstructions = puzzle.originalAppendInstructions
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
  if (changed or puzzle.checkOpen) and open(nav, puzzle.originalGoals) then
    Guided.restore(navigation)
    navigation.pendingPuzzleIntro = "The way is open"
    return false
  end
  puzzle.checkOpen = nil
  local ok
  if puzzle.kind == "boulders" then ok = boulderStep(nav, navigation, overworld)
  else ok = switchStep(nav, navigation, overworld) end
  if not ok then
    Guided.restore(navigation)
    return false
  end
  return true
end

-- Per frame.  A switch is pressed with A and the player does not move, so no step
-- refreshes the directions: when the game has been busy (the switch's text, its
-- question, the floor changing) and is free again, the directions go on by themselves.
function Guided.poll(nav)
  local navigation = nav.activeNavigation
  local puzzle = navigation and navigation.puzzle
  if not (puzzle and puzzle.kind == "switch") or nav.pendingRoute then return end
  local overworld = nav:worldForCommand()
  if not overworld then
    if puzzle.atSign or puzzle.sign and puzzle.sign.step then puzzle.busy = true end
    return
  end
  local state = puzzle.busy and nil or (puzzle.sign and puzzle.sign.step and stateOf(nav, overworld, puzzle.hidden)) or nil
  if puzzle.busy or (state and state ~= puzzle.signState) then
    puzzle.busy = nil
    if puzzle.sign then puzzle.pressed = true end
    nav:refreshActiveNavigation()
  end
end

return Guided
