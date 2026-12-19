-- What settings.lua is allowed to say, and how a value written there becomes a value the
-- planner can use.
--
-- This is the single definition of every setting: its default, what it accepts, and the
-- one-line description that also appears as the trailing comment in settings.lua. The suite
-- checks the shipped file against this table, so a setting cannot be added in one place and
-- forgotten in the other.
--
-- A bad value never breaks the mod. It is refused by name, the default for that entry stands,
-- and one line says so. Refusing rather than clamping is deliberate: silently reading 100 as
-- 1000 would grant experience nobody asked for, and nothing can take experience back.

local SettingsDef = {}

SettingsDef.DEFINITIONS = {
    {
        key = "shareTechnology",
        kind = "choice",
        choices = { "on", "off" },
        default = "on",
        description = "Share unlocked technologies across the guild, as a union; nobody ever loses one.",
    },
    {
        key = "shareLevel",
        kind = "choice",
        choices = { "catch_up", "off" },
        default = "catch_up",
        description = "Bring members below the guild's highest level up to it; off leaves each member's level alone.",
    },
    {
        key = "shareExperience",
        kind = "choice",
        choices = { "mirror", "split", "off" },
        default = "mirror",
        description = "How earned experience reaches other members: mirror gives everyone what any member earned, split pools it and divides it equally, off shares none.",
    },
    {
        key = "experienceShareRate",
        kind = "number",
        min = 0,
        max = 1000,
        default = 100,
        description = "Percent of the shared experience actually granted; 50 halves it, 0 is the same as off.",
    },
    {
        key = "levelCatchUpCeiling",
        kind = "number",
        min = 0,
        max = 100,
        default = 0,
        description = "Highest level catch-up may raise anyone to; 0 follows the guild's highest level, and 100 is the game maximum either way.",
    },
    {
        key = "maxExpPerPass",
        kind = "number",
        min = 0,
        max = 382451548,
        default = 0,
        description = "Largest experience grant a single member may receive in one pass; 0 removes the limit and lets catch-up land at once.",
    },
    {
        key = "syncIntervalSeconds",
        kind = "number",
        min = 1,
        max = 3600,
        default = 5,
        description = "Seconds between passes; a longer interval is gentler on a busy server and slower to catch a newcomer up.",
    },
    {
        key = "minimumGuildSize",
        kind = "number",
        min = 1,
        max = 100,
        default = 2,
        description = "Members a guild needs before anything is shared; 2 keeps a solo player untouched.",
    },
    {
        key = "dryRun",
        kind = "choice",
        choices = { "on", "off" },
        default = "on",
        description = "Log every change the mod would make without making any of it; on is the safe way to see what the mod would do to your save.",
    },
    {
        key = "checkForUpdates",
        kind = "boolean",
        default = true,
        description = "Whether the mod tells you when a newer version of it is published.",
    },
    {
        key = "logging",
        kind = "choice",
        choices = { "quiet", "normal", "verbose" },
        default = "normal",
        description = "How much this mod writes to the UE4SS log; quiet keeps the load line, warnings and problems.",
    },
}

function SettingsDef.byKey(key)
    for _, definition in ipairs(SettingsDef.DEFINITIONS) do
        if definition.key == key then
            return definition
        end
    end
    return nil
end

function SettingsDef.defaults()
    local out = {}
    for _, definition in ipairs(SettingsDef.DEFINITIONS) do
        out[definition.key] = definition.default
    end
    return out
end

local function coerceChoice(definition, value)
    if value == true then
        value = "on"
    elseif value == false then
        value = "off"
    end
    if type(value) ~= "string" then
        return nil
    end
    value = value:lower()
    for _, choice in ipairs(definition.choices) do
        if choice == value then
            return choice
        end
    end
    return nil
end

local function coerceBoolean(_, value)
    if type(value) == "boolean" then
        return value
    end
    return nil
end

local function coerceNumber(definition, value)
    local number = tonumber(value)
    if number == nil or number ~= number then
        return nil
    end
    number = math.floor(number)
    if number < definition.min or number > definition.max then
        return nil
    end
    return number
end

-- Returns the resolved settings and a list of one-line problems. Every key always has a value,
-- so no caller ever has to test for nil; a refused or missing entry holds its default.
function SettingsDef.normalize(raw)
    local resolved = SettingsDef.defaults()
    local problems = {}
    if raw ~= nil and type(raw) ~= "table" then
        problems[#problems + 1] = "the settings file did not return a table; every default stands"
        return resolved, problems
    end
    raw = raw or {}
    for _, definition in ipairs(SettingsDef.DEFINITIONS) do
        local value = raw[definition.key]
        if value ~= nil then
            local coerced
            if definition.kind == "choice" then
                coerced = coerceChoice(definition, value)
            elseif definition.kind == "boolean" then
                coerced = coerceBoolean(definition, value)
            else
                coerced = coerceNumber(definition, value)
            end
            if coerced == nil then
                problems[#problems + 1] = string.format(
                    "%s = %s is not a value this setting accepts; keeping %s",
                    definition.key, tostring(value), tostring(definition.default))
            else
                resolved[definition.key] = coerced
            end
        end
    end
    for key in pairs(raw) do
        if SettingsDef.byKey(key) == nil then
            problems[#problems + 1] = tostring(key) .. " is not a setting this mod has; ignoring it"
        end
    end
    table.sort(problems)
    return resolved, problems
end

-- True while the mod is planning and logging without writing anything.
function SettingsDef.isDryRun(resolved)
    return (resolved or {}).dryRun ~= "off"
end

function SettingsDef.sharesTechnology(resolved)
    return (resolved or {}).shareTechnology == "on"
end

function SettingsDef.sharesLevel(resolved)
    return (resolved or {}).shareLevel == "catch_up"
end

function SettingsDef.sharesExperience(resolved)
    local mode = (resolved or {}).shareExperience
    return mode == "mirror" or mode == "split"
end

return SettingsDef
