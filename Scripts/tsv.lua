-- The tab-separated data files this mod ships next to its scripts. One header line naming the
-- columns, one row per line; a value never contains a tab or a newline, because the generator
-- that writes these files strips both.
--
-- The parser is deliberate about failure: a row whose column count disagrees with the header is
-- a corrupt file, not a row to guess at, so the whole parse is refused with the line number.

local FsUtil = require("fsutil")

local Tsv = {}

local function stripBom(text)
    if text:sub(1, 3) == "\239\187\191" then
        return text:sub(4)
    end
    return text
end

function Tsv.split(line)
    local fields = {}
    local start = 1
    while true do
        local at = line:find("\t", start, true)
        if at == nil then
            fields[#fields + 1] = line:sub(start)
            break
        end
        fields[#fields + 1] = line:sub(start, at - 1)
        start = at + 1
    end
    return fields
end

-- Returns { header = {names}, rows = {{column = value}} }, or nil plus a reason.
function Tsv.parse(text)
    if type(text) ~= "string" then
        return nil, "no text"
    end
    local header = nil
    local rows = {}
    local number = 0
    for line in (stripBom(text) .. "\n"):gmatch("(.-)\r?\n") do
        number = number + 1
        if line ~= "" then
            local fields = Tsv.split(line)
            if header == nil then
                header = fields
            elseif #fields ~= #header then
                return nil, string.format("line %d has %d columns, the header has %d",
                    number, #fields, #header)
            else
                local row = {}
                for index, name in ipairs(header) do
                    row[name] = fields[index]
                end
                rows[#rows + 1] = row
            end
        end
    end
    if header == nil then
        return nil, "the file is empty"
    end
    return { header = header, rows = rows }
end

function Tsv.parseFile(path)
    local text, readErr = FsUtil.readFile(path)
    if text == nil then
        return nil, tostring(path) .. " " .. tostring(readErr)
    end
    return Tsv.parse(text)
end

return Tsv
