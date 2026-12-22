-- FireRed terrain classification (decision 29).  Read-only.
--
-- The metatile behaviour (MB) byte is authoritative: every special mechanic
-- in FRLG (ice, currents, spinners, waterfalls, ledges, the six kinds of
-- warp, Strength buttons, furniture) is an MB value, and the COLL byte the
-- extractor derived from it is only a coarse walkability class.  COLL is the
-- fallback for walls, water and grass.  world.stepped's `tile` on Gen 3 is
-- this same MB value.
--
-- Pokemon Access's FRLG table was read for behaviour (decision 7, nothing
-- copied): it gives ice, thin ice, cracked ice, stairs, escalators,
-- currents, spinners and the stop tile their own sounds, and warns when the
-- player stands next to a ledge they could jump.

local GameData = require("src.access.nav.gen3.GameData")

local Terrain = { SCHEMA = 1 }

local PROFILE = {
  default = { label = "path", cue = "default" },
  grass = { label = "tall grass", cue = "grass" },
  water = { label = "water", cue = "water" },
  waterfall = { label = "waterfall", cue = "waterfall", hazard = true },
  current = { label = "water current", cue = "current", hazard = true },
  ice = { label = "ice", cue = "ice" },
  thin_ice = { label = "thin ice", cue = "ice" },
  cracked_ice = { label = "cracked ice", cue = "hole", hazard = true },
  spinner = { label = "spinner", cue = "current", hazard = true },
  stop_spinner = { label = "spinner stop", cue = "pass" },
  moving_floor = { label = "moving floor", cue = "current", hazard = true },
  slope = { label = "slope", cue = "current" },
  ledge = { label = "ledge", cue = "ledge" },
  door = { label = "door", cue = "door" },
  doormat = { label = "doormat", cue = "door" },
  cave = { label = "cave entrance", cue = "door" },
  ladder = { label = "ladder", cue = "stair" },
  stairs = { label = "stairs", cue = "stair" },
  stairs_up = { label = "stairs up", cue = "stair_up" },
  stairs_down = { label = "stairs down", cue = "stair_down" },
  escalator_up = { label = "escalator up", cue = "stair_up" },
  escalator_down = { label = "escalator down", cue = "stair_down" },
  warp_panel = { label = "warp panel", cue = "door" },
  hole = { label = "hole", cue = "hole", hazard = true },
  switch = { label = "floor switch", cue = "switch" },
  counter = { label = "counter", cue = "wall" },
  boulder = { label = "boulder", cue = "boulder" },
  cut_tree = { label = "cuttable tree", cue = "bush" },
  rock = { label = "smashable rock", cue = "boulder" },
  wall = { label = "wall", cue = "wall" },
  edge = { label = "map edge", cue = "wall" },
  cracked_floor = { label = "cracked floor", cue = "hole", hazard = true },
  bumpy_slope = { label = "bumpy slope", cue = "wall" },
  rail = { label = "narrow rail", cue = "wall" },
  ash = { label = "ash", cue = "grass" },
  deep_sand = { label = "deep sand", cue = "default" },
  unknown = { label = "unknown terrain", cue = "default" },
}
Terrain.PROFILE = PROFILE

-- pokefirered include/constants/metatile_behaviors.h
local MB = {
  WATERFALL = 0x13, STRENGTH_BUTTON = 0x20, ICE = 0x23, THIN_ICE = 0x26, TRICK_HOUSE_SLIP = 0x48,
  CRACKED_ICE = 0x27, COUNTER = 0x80,
  CAVE_DOOR = 0x60, LADDER = 0x61, FALL_WARP = 0x66, REGULAR_WARP = 0x67,
  WARP_DOOR = 0x69, UP_ESCALATOR = 0x6A, DOWN_ESCALATOR = 0x6B,
}
Terrain.MB = MB

local CURRENT = { [0x50] = "right", [0x51] = "left", [0x52] = "up", [0x53] = "down" }
local SPIN = { [0x54] = "right", [0x55] = "left", [0x56] = "up", [0x57] = "down" }
local WALK = { [0x40] = "right", [0x41] = "left", [0x42] = "up", [0x43] = "down" }
local SLIDE = { [0x44] = "right", [0x45] = "left", [0x46] = "up", [0x47] = "down" }
-- Names only Ruby, Sapphire and Emerald have: upstream's canonical ids
-- (src/core/game3/mb.lua), never a game's raw byte.
local H = setmetatable({}, { __index = function(self, name)
  local value = GameData.mb(name) or false
  rawset(self, name, value)
  return value
end })
Terrain.HOENN_MB = H

-- On foot these do not take the player: the Acro Bike's bumpy slopes and rails
-- (Bike.acroCollision), the cracked floors a Mach Bike at full speed rides across and
-- anything slower falls through (step_callbacks_rse.crackedFloor).
function Terrain.needsAcroBike(beh)
  return beh ~= nil and (beh == H.BUMPY_SLOPE or beh == H.ISOLATED_VERTICAL_RAIL
    or beh == H.ISOLATED_HORIZONTAL_RAIL or beh == H.VERTICAL_RAIL or beh == H.HORIZONTAL_RAIL)
end

function Terrain.isCrackedFloor(beh)
  return beh ~= nil and (beh == H.CRACKED_FLOOR or beh == H.CRACKED_FLOOR_HOLE)
end

-- A step here drops the player, unless it is the walk's goal.
function Terrain.givesWay(beh)
  return beh == MB.CRACKED_ICE or beh == MB.FALL_WARP or Terrain.isCrackedFloor(beh)
end

local STAIR_UP = { [0x6C] = true, [0x6D] = true }
local STAIR_DOWN = { [0x6E] = true, [0x6F] = true }
local ARROW = { [0x62] = true, [0x63] = true, [0x64] = true, [0x65] = true }
local CYCLING_SLOPE = { [0xD0] = true, [0xD1] = true }

Terrain.CURRENT, Terrain.SPIN, Terrain.WALK, Terrain.SLIDE = CURRENT, SPIN, WALK, SLIDE
Terrain.STOP_SPINNING = 0x58

-- The direction a forced-movement tile carries the player in, its kind,
-- or nil.  Ice keeps the direction of travel (nil direction, "ice").
function Terrain.forced(beh)
  if beh == nil then return nil end
  if beh == MB.ICE or beh == MB.TRICK_HOUSE_SLIP then return nil, "ice" end
  if beh == H.MUDDY_SLOPE then return "down", "moving_floor" end
  if CURRENT[beh] then return CURRENT[beh], "current" end
  if SPIN[beh] then return SPIN[beh], "spinner" end
  if WALK[beh] then return WALK[beh], "moving_floor" end
  if SLIDE[beh] then return SLIDE[beh], "moving_floor" end
  if beh == MB.WATERFALL then return "down", "waterfall" end
  return nil
end

local function entityAt(world, x, y)
  for _, entity in ipairs(type(world) == "table" and world.npcs or {}) do
    if type(entity) == "table" and entity.cellX == x and entity.cellY == y
       and not entity.invisible then
      return entity
    end
  end
  return nil
end

-- The graphics of field obstacles: FireRed's numbers, or the running
-- cartridge's own constants (Terrain.GFX.BOULDER is 97 in FireRed, 87 in Emerald,
-- Ruby and Sapphire).  Read each time: the game can change in one process.
local FRLG_GFX = { ITEM_BALL = 92, CUT_TREE = 95, ROCK = 96, BOULDER = 97 }
local RSE_GFX_NAME = { ITEM_BALL = "OBJ_EVENT_GFX_ITEM_BALL", CUT_TREE = "OBJ_EVENT_GFX_CUTTABLE_TREE",
  ROCK = "OBJ_EVENT_GFX_BREAKABLE_ROCK", BOULDER = "OBJ_EVENT_GFX_PUSHABLE_BOULDER" }
local gfxByGame = {}
Terrain.GFX = setmetatable({}, { __index = function(_, key)
  local id = GameData.id()
  local row = gfxByGame[id]
  if not row then
    row = {}
    gfxByGame[id] = row
    local set = GameData.isHoenn() and GameData.constants() or nil
    local names = set and set.event_objects and set.event_objects.byName
    for name, value in pairs(FRLG_GFX) do
      row[name] = names and names[RSE_GFX_NAME[name]] or value
    end
  end
  return row[key]
end })

function Terrain.isBoulder(entity)
  local def = type(entity) == "table" and entity.def or nil
  local gfx = type(entity) == "table" and (entity.graphicsId or (def and (def.graphicsId or def.gfx))) or nil
  return tonumber(gfx) == Terrain.GFX.BOULDER and entity.passable ~= true
end

local floorSwitchAt

local function record(kind, x, y, extra)
  local profile = PROFILE[kind] or PROFILE.unknown
  local result = {
    schema = Terrain.SCHEMA, x = x, y = y, kind = kind,
    label = profile.label, cue = profile.cue, hazard = profile.hazard == true,
    confidence = "native", source = "gen3", features = {},
  }
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

-- Classify one cell of a map view (nav/gen3/World.lua).  `opts.entities`
-- (or world.npcs) supplies objects standing there.
-- Hoenn's floor switches (Mauville and Mossdeep Gym, the Trick House): the game marks
-- them by a script on the cell, not by a tile, so they sounded and read as plain floor
-- in the sonar and underfoot (decision 81).  Read once per map (Scripts.floorSwitches).
local switchCells = setmetatable({}, { __mode = "k" })
function floorSwitchAt(map, x, y)
  local def = type(map) == "table" and map.def or nil
  if type(def) ~= "table" then return false end
  local cells = switchCells[def]
  if cells == nil then
    cells = {}
    local okData, GameData = pcall(require, "src.access.nav.gen3.GameData")
    local okScripts, Scripts = pcall(require, "src.access.nav.gen3.Scripts")
    if okData and okScripts and GameData.isHoenn() then
      local okCells, list = pcall(Scripts.floorSwitches, def)
      for _, cell in ipairs(okCells and list or {}) do cells[cell.x .. "," .. cell.y] = true end
    end
    switchCells[def] = cells
  end
  return cells[x .. "," .. y] == true
end

function Terrain.classify(world, x, y, opts)
  opts = opts or {}
  local map = type(world) == "table" and world.map or nil
  if type(map) ~= "table" or type(map.inBounds) ~= "function" then
    return record("unknown", x, y)
  end
  if not map:inBounds(x, y) then return record("edge", x, y, { passable = false }) end
  local beh = map:behavior(x, y)
  local entity = entityAt(world, x, y)
  if entity then
    local gfx = tonumber(entity.graphicsId or (entity.def and entity.def.graphicsId))
    if gfx == Terrain.GFX.BOULDER then return record("boulder", x, y, { passable = false, entity = entity }) end
    if gfx == Terrain.GFX.CUT_TREE then return record("cut_tree", x, y, { passable = false, entity = entity }) end
    if gfx == Terrain.GFX.ROCK then return record("rock", x, y, { passable = false, entity = entity }) end
  end
  local warpKind = map.warpKind and map:warpKind(x, y) or nil
  if warpKind then
    local kind = "doormat"
    if warpKind == "door" then kind = "door"
    elseif warpKind == "hole" then kind = "hole"
    elseif warpKind == "pad" then kind = "warp_panel"
    elseif warpKind == "escalator" then kind = beh == MB.DOWN_ESCALATOR and "escalator_down" or "escalator_up"
    elseif warpKind == "stair" then kind = STAIR_DOWN[beh] and "stairs_down" or "stairs_up"
    elseif beh == MB.LADDER then kind = "ladder"
    elseif beh == MB.CAVE_DOOR then kind = "cave"
    elseif ARROW[beh] then kind = "doormat"
    end
    return record(kind, x, y, { passable = true, warp = true, warpKind = warpKind })
  end
  if beh == MB.FALL_WARP then return record("hole", x, y, { passable = true }) end
  if beh == MB.WATERFALL then return record("waterfall", x, y) end
  if CURRENT[beh] then return record("current", x, y, { direction = CURRENT[beh] }) end
  if SPIN[beh] then return record("spinner", x, y, { direction = SPIN[beh] }) end
  if beh == Terrain.STOP_SPINNING then return record("stop_spinner", x, y) end
  if WALK[beh] or SLIDE[beh] then
    return record("moving_floor", x, y, { direction = WALK[beh] or SLIDE[beh] })
  end
  if beh == MB.ICE or beh == MB.TRICK_HOUSE_SLIP then return record("ice", x, y) end
  if beh == MB.THIN_ICE then return record("thin_ice", x, y) end
  if beh == MB.CRACKED_ICE then return record("cracked_ice", x, y) end
  if beh == MB.STRENGTH_BUTTON then return record("switch", x, y, { passable = true }) end
  if floorSwitchAt(map, x, y) then return record("switch", x, y, { passable = true }) end
  if CYCLING_SLOPE[beh] or beh == H.MUDDY_SLOPE then return record("slope", x, y, { direction = "down" }) end
  if Terrain.isCrackedFloor(beh) then return record("cracked_floor", x, y) end
  if beh == H.BUMPY_SLOPE then return record("bumpy_slope", x, y) end
  if Terrain.needsAcroBike(beh) then return record("rail", x, y) end
  if beh == H.ASHGRASS then return record("ash", x, y, { passable = true }) end
  if beh == H.DEEP_SAND then return record("deep_sand", x, y, { passable = true }) end
  if map.isLedgeCell and map:isLedgeCell(x, y) then
    local facings = map:ledgeFacings(x, y) or {}
    local direction = next(facings)
    return record("ledge", x, y, { passable = false, direction = direction })
  end
  if map:isCounterCell(x, y) then return record("counter", x, y, { passable = false }) end
  if map:isWater(x, y) then return record("water", x, y) end
  if map:isGrass(x, y) then return record("grass", x, y, { passable = true }) end
  if map:walkableColl(x, y) and not map:overrideBlocked(x, y) then
    return record("default", x, y, { passable = true })
  end
  return record("wall", x, y, { passable = false })
end

-- Furniture the A button reads (src/core/game3/scripting/interaction_scripts.lua
-- FLAVOR and CODE rows, keyed by MB), with spoken names derived from the
-- behaviour names.  `faceUp`: only read when the player faces up.  `scenery`:
-- the game's flavor lines (FLAVOR rows), so they are listed under Misc, not
-- Objects or All (decisions 34 and 36).  The PC, wall map, Battle Records and
-- Questionnaire do something, so they stay.
Terrain.FURNITURE = {
  [0x81] = { label = "Bookshelf", scenery = true }, [0x82] = { label = "Mart Shelf", scenery = true },
  [0x83] = { label = "PC" }, [0x85] = { label = "Town Map" },
  [0x86] = { label = "TV", faceUp = true, scenery = true },
  [0x87] = { label = "Pok\195\169mon Center Sign", faceUp = true, scenery = true },
  [0x88] = { label = "Mart Sign", faceUp = true, scenery = true },
  [0x89] = { label = "Cabinet", scenery = true }, [0x8A] = { label = "Kitchen", scenery = true },
  [0x8B] = { label = "Dresser", scenery = true }, [0x8C] = { label = "Snacks", scenery = true },
  [0x8E] = { label = "Battle Records", faceUp = true },
  [0x8F] = { label = "Questionnaire" },
  [0x90] = { label = "Food", scenery = true }, [0x93] = { label = "Blueprints", scenery = true },
  [0x94] = { label = "Painting", scenery = true }, [0x95] = { label = "Machine", scenery = true },
  [0x96] = { label = "Telephone", scenery = true }, [0x97] = { label = "Computer", scenery = true },
  [0x98] = { label = "Poster", scenery = true }, [0x99] = { label = "Food", scenery = true },
  [0x9A] = { label = "Trash Can", scenery = true }, [0x9B] = { label = "Cup", scenery = true },
  [0x9C] = { label = "Window", scenery = true }, [0x9D] = { label = "Window", scenery = true },
  [0x9E] = { label = "Blinking Lights", scenery = true }, [0x9F] = { label = "Tools", scenery = true },
  [0xA0] = { label = "Machine", scenery = true }, [0xA1] = { label = "Video Game", scenery = true },
}

-- Ruby, Sapphire and Emerald's own furniture, by name (the importer's interaction
-- pack answers A on these; upstream src/core/game3/scripting/interaction_scripts.lua).
for name, row in pairs({
  PICTURE_BOOK_SHELF = { label = "Bookshelf", scenery = true },
  POKEMON_CENTER_BOOKSHELF = { label = "Bookshelf", scenery = true },
  VASE = { label = "Vase", scenery = true },
  TRASH_CAN = { label = "Trash Can", scenery = true },
  SHOP_SHELF = { label = "Shop Shelf", scenery = true },
  BLUEPRINT = { label = "Blueprint", scenery = true },
  SLOT_MACHINE = { label = "Slot Machine" },
  ROULETTE = { label = "Roulette" },
  POKEBLOCK_FEEDER = { label = "Pok\195\169block Feeder" },
  CABLE_BOX_RESULTS_1 = { label = "Link Results" },
  CABLE_BOX_RESULTS_2 = { label = "Link Results" },
  WIRELESS_BOX_RESULTS = { label = "Link Results" },
  TRAINER_HILL_TIMER = { label = "Trainer Hill Timer" },
  SECRET_BASE_PC = { label = "Secret Base PC" },
  SECRET_BASE_REGISTER_PC = { label = "Registry PC" },
  PLAYER_ROOM_PC_ON = { label = "PC" },
  SKY_PILLAR_CLOSED_DOOR = { label = "Closed Door", faceUp = true },
  CLOSED_SOOTOPOLIS_DOOR = { label = "Closed Door", faceUp = true },
  TRICK_HOUSE_PUZZLE_DOOR = { label = "Trick House Door", faceUp = true },
}) do
  local id = GameData.mb(name)
  if id then Terrain.FURNITURE[id] = row end
end

-- Spots the Secret Power move opens (fldeff_misc, MB_SECRET_BASE_SPOT_*): the closed
-- ones, for the object list.
local SECRET_SPOTS = {}
for _, name in ipairs({ "RED_CAVE", "BROWN_CAVE", "YELLOW_CAVE", "TREE_LEFT", "SHRUB", "BLUE_CAVE", "TREE_RIGHT" }) do
  local id = GameData.mb("SECRET_BASE_SPOT_" .. name)
  if id then SECRET_SPOTS[id] = true end
end
function Terrain.isSecretBaseSpot(beh) return SECRET_SPOTS[beh] == true end

return Terrain
