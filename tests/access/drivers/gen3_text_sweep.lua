-- Every text of a Gen 3 cartridge reaches speech (gen2_text_sweep.lua's check, for
-- FireRed, LeafGreen, Ruby, Sapphire and Emerald): each text in the game's own script
-- cache is shown in the field message box (src/ui/game3/message.lua), A pressed through
-- its pages, and what Speech.say was given is compared with the pages the box held,
-- word by word.  Texts that lose words are tried once more with time around them, as a
-- lone box in play; what is lost again is logged MISSING.  A spoken line that holds a
-- raw tag, brace or control byte is logged RAW.  TEXT_STEP=n takes every nth text;
-- TEXT_FROM=n starts at the nth; TEXT_KEYS=a,b only those keys.
-- Harness only: nothing here plays a script.  Silent, so a test pass, not heard.
return function(game)
  local h = dofile("tests/access/drivers/gen3_nav_lib.lua").new(game)
  local U = h.U
  if not h.boot() then U.log("RESULT", "gen3_text_sweep", "NO CHECKS -- no game") return end
  h.giveParty()
  local Message = require("src.ui.game3.message")
  local version = require("src.access.nav.gen3.GameData").id()
  local bundle = require("src.core.game3.scripting.space").ensureBundle()
  local keys = {}
  local only = os.getenv("TEXT_KEYS")
  if only then
    for key in only:gmatch("[^,]+") do keys[#keys + 1] = key end
  else
    for key, ir in pairs(bundle.text or {}) do
      if type(key) == "string" and type(ir) == "table" then keys[#keys + 1] = key end
    end
    table.sort(keys)
  end
  local step = tonumber(os.getenv("TEXT_STEP")) or 1
  local from = tonumber(os.getenv("TEXT_FROM")) or 1

  local function wordsOf(text)
    local list = {}
    -- a picture glyph ({PKMN}, {LV}) is spoken as its word, which is not in the box's text
    for word in tostring(text):gsub("{[^}]*}", " "):gsub("%-%s*%c%s*", ""):gsub("[^%a\128-\255]+", " "):lower():gmatch("%S+") do
      if #word > 1 then list[#list + 1] = word end
    end
    return list
  end
  local function squash(text) return (tostring(text):gsub("[^%a\128-\255]+", ""):lower()) end

  -- Shows one text and reads it to its end.  Returns what the box held (its pages),
  -- what was said, and whether it closed.
  local function show(key, patient)
    if patient then h.settle(60, true, 30) end
    h.heard()
    local closed = false
    -- the first pass shows each page at once (TEXT SPEED has nothing to do with what is
    -- said); the second prints it as play does
    local ok, why = pcall(Message.show, bundle.text[key], { done = function() closed = true end, speed = (not patient) and 0 or nil })
    if not ok then return nil, tostring(why) end
    local pages = {}
    for _, page in ipairs(Message._pages or {}) do pages[#pages + 1] = tostring(page) end
    U.wait(patient and 45 or 4)
    local frames = 0
    while not closed and Message.isOpen() and frames < 3000 do
      h.tap("a", patient and 25 or 3)
      frames = frames + (patient and 27 or 5)
    end
    local stuck = Message.isOpen() and not closed
    if stuck then pcall(Message.close) end
    U.wait(patient and 30 or 2)
    return table.concat(pages, "\n"), h.heard(), not stuck
  end
  local function lostWords(box, heard)
    local flat, lost = squash(heard), {}
    for _, word in ipairs(wordsOf(box)) do
      if not flat:find(word, 1, true) then lost[#lost + 1] = word end
    end
    return lost
  end
  local function raw(heard)
    return heard:find("[{}%[%]\\_$]") ~= nil or heard:find("%c") ~= nil or heard:find("0x%x%x") ~= nil
  end

  local shown, errors, battleOnly, stuck, rawCount, retry = 0, 0, 0, 0, 0, {}
  for index = from, #keys, step do
    local key = keys[index]
    local box, heard, closed = show(key, false)
    if box == nil and heard:find("battle text placeholder", 1, true) then
      -- a battle line with a blank only a battle fills; the battle drivers cover those
      battleOnly = battleOnly + 1
    elseif box == nil then
      errors = errors + 1
      U.log("ERROR", version, key, heard)
    else
      shown = shown + 1
      if not closed then stuck = stuck + 1 U.log("STUCK", version, key, (box:sub(1, 60):gsub("%c", "/"))) end
      if raw(heard) then rawCount = rawCount + 1 U.log("RAW", version, key, heard:sub(1, 160)) end
      local lost = lostWords(box, heard)
      if #lost > 0 then retry[#retry + 1] = { key = key, words = lost } end
    end
    if index % 500 == 0 then U.log("AT", index, #keys) end
  end
  local missing = 0
  for _, entry in ipairs(retry) do
    local box, heard = show(entry.key, true)
    local lost = box and lostWords(box, heard) or { "(error)" }
    if #lost > 0 then
      missing = missing + 1
      U.log("MISSING", version, entry.key, table.concat(lost, " "):sub(1, 80), "| box:", (tostring(box):sub(1, 110):gsub("%c", "/")),
        "| said:", tostring(heard):sub(1, 110))
    end
  end
  U.log("SWEEP", version, "texts", #keys, "shown", shown, "battle-only, skipped", battleOnly, "errors", errors, "lost at harness speed", #retry,
    "lost with time around it", missing, "raw", rawCount, "stuck", stuck)
  U.log(missing == 0 and rawCount == 0 and errors == 0 and "PASS" or "FAIL", "gen3_text_sweep " .. version)
end
