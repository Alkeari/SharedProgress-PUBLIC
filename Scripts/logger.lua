-- Every line this mod writes to UE4SS.log, behind the `logging` setting.
--
-- Three levels, matching the setting: quiet keeps the load line, warnings and problems;
-- normal adds the per-pass summary; verbose adds a line per member per pass. A "warn" line
-- is anything the host needs regardless of the setting: a refused value, a gate that closed,
-- a self-disable.
--
-- The offline suite reads lines out of `Logger.sink` instead of the log, which is why nothing
-- here calls print directly except when no sink is set.

local Logger = {}

local PREFIX = "[SharedProgress] "

local VERBOSITY = { quiet = 1, normal = 2, verbose = 3 }
local LINE_LEVEL = { warn = 1, normal = 2, verbose = 3 }

Logger.verbosity = VERBOSITY.normal
Logger.sink = nil

function Logger.levels()
    return VERBOSITY
end

-- Returns the level actually in force, so a rejected name leaves the previous one standing.
function Logger.setLevel(name)
    local level = VERBOSITY[tostring(name or "")]
    if level ~= nil then
        Logger.verbosity = level
    end
    return Logger.verbosity
end

-- True when the line was emitted, false when the setting suppressed it.
function Logger.write(message, level)
    if (LINE_LEVEL[level] or LINE_LEVEL.normal) > Logger.verbosity then
        return false
    end
    local line = PREFIX .. tostring(message)
    if Logger.sink ~= nil then
        Logger.sink(line)
    else
        print(line .. "\n")
    end
    return true
end

function Logger.warn(message)
    return Logger.write(message, "warn")
end

function Logger.info(message)
    return Logger.write(message, "normal")
end

function Logger.verbose(message)
    return Logger.write(message, "verbose")
end

return Logger
