-- The one place the accessibility layer speaks from.
--
-- Callers say what to announce and whether it replaces stale speech:
--   Speech.say("Pokemon Center", { interrupt = true })   -- new focus
--   Speech.say("It's super effective!")                   -- queued after
-- Focus changes should interrupt, so moving through a menu never builds a
-- backlog of old item names.  The backend is Prism (speech/PrismBackend.lua);
-- tests inject a fake through Speech.start({ backend = ... }).

local Logger = require("src.core.Logger")

local Speech = {}

local backend = nil
local status = "not started"
-- POKEPORT_ACCESS_TRACE=1 logs every utterance, so scripted runs can check
-- what would be spoken without anyone listening.
local trace = os.getenv("POKEPORT_ACCESS_TRACE") == "1"
-- POKEPORT_ACCESS_SILENT=1 keeps the trace but never reaches the screen
-- reader, so scripted runs do not talk over the person at the computer.
local silent = os.getenv("POKEPORT_ACCESS_SILENT") == "1"
-- The last screen speech (opts.screen), for "read screen text" commands.
local lastScreen = nil

-- Opens the backend once.  Returns true when speech is available; otherwise
-- false, and Speech.status() keeps the reason for diagnostics.
function Speech.start(opts)
  opts = opts or {}
  if backend then return true end
  if opts.backend then
    backend = opts.backend
  elseif silent then
    -- A silent run never opens Prism.  Muting only the text still let every "stop
    -- speaking" through to the screen reader (Prism's Orca backend sends it over D-Bus),
    -- so scripted test games cut off the speech of whoever was using the computer
    -- (2026-12-21).  The trace and the last-text record work as before.
    backend = {
      name = "silent",
      say = function() return true end,
      stop = function() return true end,
      close = function() return true end,
      supports = function() return false end,
    }
  else
    local PrismBackend = require("src.access.speech.PrismBackend")
    local opened, err = PrismBackend.open(opts)
    if not opened then
      status = "unavailable: " .. tostring(err)
      Logger.error("[access] speech %s", status)
      return false
    end
    backend = opened
  end
  status = "ready: " .. tostring(backend.name)
  Logger.info("[access] speech %s", status)
  return true
end

function Speech.available()
  return backend ~= nil
end

function Speech.status()
  return status
end

-- Prism refuses some text as invalid UTF-8, even when the bytes check out:
-- "but good luck…" was refused in Crystal while "Um… I don't know" was not
-- (2026-11-03; the cause inside Prism is not known).  A refused line is
-- spoken again in plain ASCII rather than lost.
local ASCII_FOR = { ["…"] = "...", ["é"] = "e", ["É"] = "E", ["№"] = "number ",
  ["♂"] = " male", ["♀"] = " female", ["’"] = "'", ["“"] = '"', ["”"] = '"' }

local function plainAscii(text)
  for symbol, plain in pairs(ASCII_FOR) do
    text = text:gsub(symbol, plain)
  end
  return (text:gsub("[\128-\255]", ""))
end

-- Returns true when the text was handed to the backend.  Empty text is a
-- caller bug worth seeing in the log, not something to speak.
function Speech.say(text, opts)
  if not backend then return false end
  text = text ~= nil and tostring(text) or ""
  if text:match("^%s*$") then
    Logger.warn("[access] ignored empty speech")
    return false
  end
  local interrupt = opts and opts.interrupt or false
  if opts and opts.screen then lastScreen = text end
  if trace then Logger.info("[access] say%s: %s", interrupt and "!" or "", text) end
  if silent then return true end
  local ok, err = backend:say(text, interrupt)
  if not ok and tostring(err):find("UTF", 1, true) then
    local plain = plainAscii(text)
    if plain ~= text and not plain:match("^%s*$") then
      Logger.warn("[access] speech refused as invalid UTF-8, spoken as ASCII: %s", plain)
      ok, err = backend:say(plain, interrupt)
    end
  end
  if not ok then Logger.warn("[access] speech failed: %s", tostring(err)) end
  return ok
end

function Speech.lastScreenText()
  return lastScreen
end

function Speech.stop()
  if not backend then return false end
  return backend:stop()
end

function Speech.shutdown()
  if backend then backend:close() end
  backend = nil
  status = "stopped"
end

return Speech
