-- The game's own level curve, read from ExpTable.tsv (generated from DT_PalExpTable).
--
-- Level is not stored anywhere in Palworld: it is a lookup of cumulative experience against
-- this table, which is what PalExpDatabase:CalcLevelFromTotalExp does. That is the whole reason
-- "share level" can only ever mean "grant the experience difference", and why this table is the
-- ceiling on every experience grant this mod plans.

local FsUtil = require("fsutil")
local Tsv = require("tsv")

local ExpTable = {}

ExpTable.MAX_LEVEL = 100

local function defaultPath()
    return FsUtil.join(FsUtil.scriptDirectory(), "ExpTable.tsv")
end

-- Returns a curve, or nil plus a reason. The curve is the object every caller works with; the
-- module holds no global state, so the suite can load several.
function ExpTable.load(path)
    local parsed, err = Tsv.parseFile(path or defaultPath())
    if parsed == nil then
        return nil, err
    end
    local totals = {}
    local count = 0
    for _, row in ipairs(parsed.rows) do
        local level = tonumber(row.Level)
        local total = tonumber(row.TotalEXP)
        if level == nil or total == nil then
            return nil, "a row has a non-numeric Level or TotalEXP"
        end
        if totals[level] ~= nil then
            return nil, "level " .. tostring(level) .. " appears twice"
        end
        totals[level] = math.floor(total)
        count = count + 1
    end
    if count == 0 then
        return nil, "the curve has no rows"
    end
    local highest = 0
    for level in pairs(totals) do
        if level > highest then
            highest = level
        end
    end
    for level = 1, highest do
        if totals[level] == nil then
            return nil, "level " .. tostring(level) .. " is missing from the curve"
        end
        if level > 1 and totals[level] <= totals[level - 1] then
            return nil, "the curve does not rise at level " .. tostring(level)
        end
    end
    local curve = { totals = totals, maxLevel = highest, count = count }
    return setmetatable(curve, { __index = ExpTable })
end

function ExpTable.totalForLevel(curve, level)
    level = tonumber(level)
    if level == nil then
        return nil
    end
    return curve.totals[math.floor(level)]
end

-- The level that much cumulative experience buys: the highest level whose entry cost is met.
-- Below the level-1 entry is still level 1, and above the last entry is the last level, exactly
-- as the game's own table lookup behaves at both ends.
function ExpTable.levelForTotal(curve, total)
    total = tonumber(total)
    if total == nil then
        return nil
    end
    local level = 1
    for candidate = 1, curve.maxLevel do
        if total >= curve.totals[candidate] then
            level = candidate
        else
            break
        end
    end
    return level
end

-- Experience still owed to stand at `level`, never negative: a member already past the target
-- is owed nothing, and nothing this mod does can take the surplus back.
function ExpTable.expToReach(curve, level, currentTotal)
    local target = ExpTable.totalForLevel(curve, level)
    if target == nil then
        return nil
    end
    local owed = target - (tonumber(currentTotal) or 0)
    if owed <= 0 then
        return 0
    end
    return math.floor(owed)
end

-- The hard ceiling on any grant: nobody is ever given experience past the last row of the
-- game's own curve.
function ExpTable.headroom(curve, currentTotal)
    local ceiling = curve.totals[curve.maxLevel]
    local room = ceiling - (tonumber(currentTotal) or 0)
    if room <= 0 then
        return 0
    end
    return math.floor(room)
end

return ExpTable
