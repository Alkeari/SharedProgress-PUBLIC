-- The crash guard. A native call into the game that dereferences something the game has not built
-- yet kills the whole process, and no pcall catches that. So before each kind of native call this
-- mod makes, the name of that kind is written to a file beside this script, and the file is removed
-- once the pass is over. If the game dies mid-call, the file survives the crash; on the next launch
-- the mod reads it, names the call in the log, and never makes that kind of call again for this
-- version of the mod. A crash this mod causes can therefore happen once at most, never twice.
--
-- Nothing here touches a UObject, so it runs unchanged under desktop Lua in the offline suite.

local FsUtil = require("fsutil")

local Guard = {}

-- Kept two folders up (UE4SS\Mods), outside this mod's own folder, because the loader replaces
-- that folder on a reinstall and would erase the mark of the call the game died in.
local scripts = FsUtil.scriptDirectory()
local directory = FsUtil.parent(FsUtil.parent(scripts) or "") or scripts
local crumbPath = FsUtil.join(directory, "SharedProgress.crashguard.txt")
local quarantinePath = FsUtil.join(directory, "SharedProgress.quarantine.txt")

local current = nil
local quarantined = {}
local version = "?"

function Guard.paths(crumb, quarantine)
    crumbPath, quarantinePath = crumb, quarantine
end

local function writeFile(path, text)
    local file = io.open(path, "wb")
    if file == nil then
        return false
    end
    file:write(text)
    file:close()
    return true
end

local function saveQuarantine()
    local lines = { "version=" .. version }
    for step in pairs(quarantined) do
        lines[#lines + 1] = step
    end
    table.sort(lines)
    writeFile(quarantinePath, table.concat(lines, "\n") .. "\n")
end

-- Called once at boot. Returns the step that crashed the last session, or nil.
function Guard.load(modVersion)
    version = tostring(modVersion or "?")
    quarantined = {}
    local text = FsUtil.readFile(quarantinePath)
    if text ~= nil then
        local saved = text:match("version=([^\r\n]*)")
        if saved == version then
            for line in text:gmatch("[^\r\n]+") do
                if not line:match("^version=") then
                    quarantined[line] = true
                end
            end
        end
    end
    local crashed = FsUtil.readFile(crumbPath)
    crashed = crashed ~= nil and crashed:match("^%s*(.-)%s*$") or nil
    if crashed ~= nil and crashed ~= "" then
        quarantined[crashed] = true
        os.remove(crumbPath)
    else
        crashed = nil
    end
    saveQuarantine()
    return crashed
end

function Guard.quarantined(step)
    return quarantined[step] == true
end

function Guard.list()
    local steps = {}
    for step in pairs(quarantined) do
        steps[#steps + 1] = step
    end
    table.sort(steps)
    return steps
end

-- Runs fn as a native call of kind `step`. Returns ok, value like pcall; a quarantined step is
-- never run and returns false.
function Guard.call(step, fn)
    if quarantined[step] then
        return false, "quarantined"
    end
    if current ~= step then
        current = step
        writeFile(crumbPath, step)
    end
    return pcall(fn)
end

-- The pass is over: nothing native is in flight.
function Guard.idle()
    if current ~= nil then
        current = nil
        os.remove(crumbPath)
    end
end

return Guard
