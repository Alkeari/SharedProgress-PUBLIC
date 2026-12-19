-- The technology vocabulary: every row of the game's DT_TechnologyRecipeUnlock, read from
-- TechnologyReference.tsv (generated from the game data and regenerated after a game
-- update). Nothing in this mod hardcodes a technology name.
--
-- The mod never reimplements the game's eligibility rules; it asks the target member's own
-- PalTechnologyData whether an unlock is legal for him. What this catalog is for is the other
-- half: knowing that a name exists at all before it is ever handed to an engine call, ordering
-- a plan the same way every pass, and telling a host in his own words why a member is stuck.
--
-- Three of the gates the table carries are per-player and can leave a member legitimately
-- unable to receive a technology forever, which is correct behavior rather than a failure:
-- a tower boss he has not beaten himself, another technology he has not unlocked, and a guild
-- lab research that is not finished.

local FsUtil = require("fsutil")
local Tsv = require("tsv")

local Technology = {}

local NONE = "None"

local function defaultPath()
    return FsUtil.join(FsUtil.scriptDirectory(), "TechnologyReference.tsv")
end

local function optional(value)
    if value == nil or value == "" or value == NONE then
        return nil
    end
    return value
end

-- Returns a catalog, or nil plus a reason. A file that disagrees with itself is refused whole:
-- a half-read vocabulary would silently narrow what the union can offer.
function Technology.load(path)
    local parsed, err = Tsv.parseFile(path or defaultPath())
    if parsed == nil then
        return nil, err
    end
    local rows = {}
    local byName = {}
    for index, raw in ipairs(parsed.rows) do
        local name = raw.RowName
        if name == nil or name == "" then
            return nil, "row " .. index .. " has no RowName"
        end
        if byName[name] ~= nil then
            return nil, "technology " .. name .. " appears twice"
        end
        local levelCap = tonumber(raw.LevelCap)
        local cost = tonumber(raw.Cost)
        if levelCap == nil or cost == nil then
            return nil, "technology " .. name .. " has a non-numeric LevelCap or Cost"
        end
        local row = {
            name = name,
            displayName = (raw.DisplayName ~= nil and raw.DisplayName ~= "") and raw.DisplayName
                or name,
            levelCap = math.floor(levelCap),
            cost = math.floor(cost),
            tier = math.floor(tonumber(raw.Tier) or 0),
            isBossTechnology = raw.IsBossTechnology == "1",
            requireTowerBoss = optional(raw.RequireDefeatTowerBoss),
            requireTechnology = optional(raw.RequireTechnology),
            requireResearchId = optional(raw.RequireResearchId),
            order = index,
        }
        rows[#rows + 1] = row
        byName[name] = row
    end
    if #rows == 0 then
        return nil, "the vocabulary has no rows"
    end
    for _, row in ipairs(rows) do
        if row.requireTechnology ~= nil and byName[row.requireTechnology] == nil then
            return nil, "technology " .. row.name .. " requires " .. row.requireTechnology
                .. ", which is not in the vocabulary"
        end
    end
    -- FName compares without case, and the game hands a name back in whatever case it was first
    -- registered in, which need not be the DataTable row's: an exact-case lookup alone read every
    -- unlocked name as unknown and left the guild's union empty (Nexus 5a55ab614b0fc1ed).
    local byLower = {}
    for _, row in ipairs(rows) do
        byLower[string.lower(row.name)] = row
    end
    local catalog = { rows = rows, byName = byName, byLower = byLower, count = #rows }
    return setmetatable(catalog, { __index = Technology })
end

function Technology.get(catalog, name)
    if name == nil then
        return nil
    end
    local key = tostring(name)
    local row = catalog.byName[key]
    if row == nil and catalog.byLower ~= nil then
        row = catalog.byLower[string.lower(key)]
    end
    return row
end

-- The catalog's own spelling of a name, so names read from the game and names in the plan meet.
function Technology.canonical(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.name or name
end

function Technology.has(catalog, name)
    return Technology.get(catalog, name) ~= nil
end

function Technology.displayNameOf(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.displayName or tostring(name)
end

function Technology.isBossTechnology(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.isBossTechnology or false
end

-- The tower boss a member must have beaten himself, or nil. A per-player record, so a guild
-- cannot satisfy it for him.
function Technology.towerBossFor(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.requireTowerBoss or nil
end

-- The guild lab research this row waits on, or nil. Guild-level, so it clears for everyone at
-- once when the research finishes.
function Technology.researchFor(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.requireResearchId or nil
end

function Technology.prerequisiteFor(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.requireTechnology or nil
end

function Technology.levelCapOf(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.levelCap or nil
end

function Technology.costOf(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.cost or nil
end

-- Where a name sits in the file, which is what gives a plan the same order every pass.
function Technology.orderOf(catalog, name)
    local row = Technology.get(catalog, name)
    return row ~= nil and row.order or nil
end

-- The given names in catalog order, with anything unknown dropped. Order is a correctness
-- property here, not a nicety: the same roster must produce the same plan text every pass, so a
-- host reading two dry runs can see what actually changed.
function Technology.inOrder(catalog, names)
    local out = {}
    for _, name in ipairs(names or {}) do
        if Technology.has(catalog, name) then
            out[#out + 1] = name
        end
    end
    table.sort(out, function(left, right)
        return catalog.byName[left].order < catalog.byName[right].order
    end)
    return out
end

-- Counts the host can be told and the suite can assert on, computed rather than written down.
function Technology.summary(catalog)
    local summary = {
        total = catalog.count,
        boss = 0,
        towerBossGated = 0,
        technologyGated = 0,
        researchGated = 0,
        minLevelCap = nil,
        maxLevelCap = nil,
        minCost = nil,
        maxCost = nil,
    }
    for _, row in ipairs(catalog.rows) do
        if row.isBossTechnology then
            summary.boss = summary.boss + 1
        end
        if row.requireTowerBoss ~= nil then
            summary.towerBossGated = summary.towerBossGated + 1
        end
        if row.requireTechnology ~= nil then
            summary.technologyGated = summary.technologyGated + 1
        end
        if row.requireResearchId ~= nil then
            summary.researchGated = summary.researchGated + 1
        end
        if summary.minLevelCap == nil or row.levelCap < summary.minLevelCap then
            summary.minLevelCap = row.levelCap
        end
        if summary.maxLevelCap == nil or row.levelCap > summary.maxLevelCap then
            summary.maxLevelCap = row.levelCap
        end
        if summary.minCost == nil or row.cost < summary.minCost then
            summary.minCost = row.cost
        end
        if summary.maxCost == nil or row.cost > summary.maxCost then
            summary.maxCost = row.cost
        end
    end
    return summary
end

return Technology
