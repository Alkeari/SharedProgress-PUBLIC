-- Reading files, and finding this mod's own folders. Nothing here touches a UObject, so it is
-- safe off the game thread and it runs unchanged under desktop Lua in the offline suite.

local FsUtil = {}

function FsUtil.readFile(path)
    local file = io.open(path, "rb")
    if file == nil then
        return nil, "could not be opened"
    end
    local ok, text = pcall(function() return file:read("*a") end)
    pcall(function() file:close() end)
    if not ok or type(text) ~= "string" then
        return nil, "could not be read"
    end
    return text
end

function FsUtil.scriptDirectory()
    local source = debug.getinfo(1, "S").source:gsub("^@", "")
    return source:match("^(.*)[/\\][^/\\]+$") or "."
end

function FsUtil.parent(path)
    return (tostring(path or ""):match("^(.*)[/\\][^/\\]+$"))
end

function FsUtil.join(directory, name)
    return tostring(directory or "") .. "\\" .. tostring(name or "")
end

return FsUtil
