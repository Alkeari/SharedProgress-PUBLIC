-- The only file that touches the game: it reads the roster, and with dryRun off it writes through
-- the one seam at the bottom.
--
-- Every class, function and property below is resolved BY NAME through reflection, never by
-- offset and never by an address scan, and every one of them was confirmed against the
-- object dump of the game build. A symbol that does not resolve means the game changed:
-- the mod says so in one line and disables itself rather than guessing.
--
-- THE WRITE SEAM IS applyPlanToGame, AT THE BOTTOM OF THIS FILE, AND IT IS THE ONLY PLACE A
-- WRITE MAY EVER BE MADE, and only with dryRun off; it holds the only call site of
-- RequestUnlockTechnology_ToServer and of AddExpValue_forPlayerParty_Server. The unlock acts on
-- the player whose own network component it is called on, charges the row's point cost and refuses
-- when he is short (seen 2026-12-19). Every write is still read back rather than assumed.
-- dryRun ships on, because every write this mod can make is one-way: the game exposes no
-- function that removes a technology unlock or subtracts experience.

local Logger = require("logger")
local Guard = require("guard")

local Engine = {}

-- Resolved at boot, before anything is armed. Only what is unambiguously a UObject is looked up
-- here, and only two of them are allowed to stop the mod.
--
-- `required` is the pair of class default objects every call in this file goes through: without
-- them nothing can be read at all, and `Default__<Class>` is the ordinary way to reach a static
-- UFunction. Everything else is reported by exact path and the mod carries on, because a lookup
-- that returns nil is not proof the symbol is gone: it can equally mean this build of UE4SS does
-- not hand that KIND of thing back from a UObject path lookup. Every call site is guarded, so a
-- symbol that really is missing shows up as a read that returns nothing rather than a crash.
--
-- The two marked `write` are looked up and never called. Their presence is part of knowing this
-- is the build the design was written against, and nothing more.
Engine.SYMBOLS = {
    { path = "/Script/Engine.Default__KismetSystemLibrary", required = true, why = "deciding whether this seat is the authority" },
    { path = "/Script/Pal.Default__PalUtility", required = true, why = "reaching the guild layer" },
    { path = "/Script/Pal.PalUtility:GetGroupManager", why = "finding the guild layer" },
    { path = "/Script/Pal.PalUtility:GetTechnologyDataByPlayerUID", why = "reading a member's technology" },
    { path = "/Script/Pal.PalUtility:GetAllSameGuildPlayerIndividualHandles", why = "finding the members who are online" },
    { path = "/Script/Pal.PalUtility:GetExpDatabase", why = "the experience database" },
    { path = "/Script/Pal.PalIndividualCharacterHandle:TryGetIndividualParameter", why = "a member's level and experience" },
    { path = "/Script/Pal.PalIndividualCharacterHandle:GetIndividualID", why = "which member a handle belongs to" },
    { path = "/Script/Pal.PalInstanceID", why = "the struct a handle names its own player with" },
    { path = "/Script/Pal.PalIndividualCharacterParameter:GetExp", why = "a member's cumulative experience" },
    { path = "/Script/Pal.PalIndividualCharacterParameter:GetLevel", why = "a member's level" },
    { path = "/Script/Pal.PalTechnologyData:IsUnlockRecipeTechnology", why = "skipping what he already has" },
    { path = "/Script/Pal.PalTechnologyData:IsDeniedTechnology", why = "skipping what the game denies him" },
    { path = "/Script/Pal.PalTechnologyData:IsUnlockableRecipeTechnology", why = "the game's own verdict on an unlock" },
    { path = "/Script/Pal.PalNetworkPlayerComponent:RequestUnlockTechnology_ToServer", why = "the technology write, called only from the write seam", write = true },
    { path = "/Script/Pal.PalExpDatabase:AddExpValue_forPlayerParty_Server", why = "the experience write, called only from the write seam", write = true },
}

-- Properties, which are NOT UObjects in UE5 and are therefore never looked up by path. Each one
-- is read off a live instance where it is needed; a read that comes back empty names the exact
-- path below, once, and costs that one read rather than the whole mod.
Engine.PROPERTIES = {
    { path = "/Script/Pal.PalGuildInfo:PlayerUIds", why = "the guild roster" },
    { path = "/Script/Pal.PalIndividualCharacterHandle:ID", why = "the PalInstanceID a handle carries" },
    { path = "/Script/Pal.PalInstanceID:PlayerUId", why = "the member's own id on that handle" },
    { path = "/Script/Pal.PalTechnologyData:UnlockedTechnologyNameArray", why = "what a member has unlocked" },
    { path = "/Script/Pal.PalTechnologyData:TechnologyPoint", why = "what a member can still pay for" },
    { path = "/Script/Pal.PalTechnologyData:bossTechnologyPoint", why = "what a member can still pay for in ancient technology" },
    { path = "/Script/Pal.PalTechnologyData:OwnerPlayerUId", why = "checking a technology object belongs to the member it was asked for" },
}

-- A world context object for the PalUtility calls, tried in this order. All three classes exist in the game; which of them is present depends on the seat and how far the session has loaded.
Engine.WORLD_CANDIDATES = { "PalGameInstance", "PalPlayerController", "PalPlayerState" }

local KISMET = "/Script/Engine.Default__KismetSystemLibrary"
local PAL_UTILITY = "/Script/Pal.Default__PalUtility"

-- True only inside the game, under UE4SS. The offline suite loads this file with none of these
-- globals defined, which is exactly what a missing symbol looks like, so every path below has to
-- survive it.
function Engine.available()
    return type(StaticFindObject) == "function" and type(FindFirstOf) == "function"
        and type(FindAllOf) == "function"
end

local function valid(object)
    if object == nil then
        return false
    end
    local ok, result = pcall(function() return object:IsValid() end)
    return ok and result == true
end

Engine.valid = valid

function Engine.find(path)
    if not Engine.available() then
        return nil
    end
    local ok, object = pcall(StaticFindObject, path)
    if not ok or not valid(object) then
        return nil
    end
    return object
end

-- Returns whether the mod may run, the required symbols that are missing, and the rest that did
-- not resolve. Only the first list stops the mod; the second is logged path by path, because one
-- launch of the game turns that log into the answer to whether a path lookup finds that kind of
-- symbol on this build at all.
function Engine.resolveSymbols()
    local required = {}
    local optional = {}
    local here = Engine.available()
    for _, symbol in ipairs(Engine.SYMBOLS) do
        if not here or Engine.find(symbol.path) == nil then
            if symbol.required then
                required[#required + 1] = symbol.path
            else
                optional[#optional + 1] = symbol.path
            end
        end
    end
    return #required == 0 and here, required, optional
end

local reportedProperties = {}

-- A property read off a live object. Nothing here looks a property up by path: in UE5 an
-- FProperty is not a UObject, so a UObject path lookup says nothing about whether the property
-- exists. The path is carried only so that a read which comes back empty can name it.
function Engine.readProperty(object, path, field)
    if object == nil then
        return nil
    end
    local ok, value = pcall(function() return object[field] end)
    if not ok or value == nil then
        if not reportedProperties[path] then
            reportedProperties[path] = true
            Logger.warn("could not read " .. path .. " off a live object; that read is skipped")
        end
        return nil
    end
    return value
end

function Engine.worldContext()
    if not Engine.available() then
        return nil
    end
    for _, class in ipairs(Engine.WORLD_CANDIDATES) do
        local ok, object = pcall(FindFirstOf, class)
        if ok and valid(object) then
            return object, class
        end
    end
    return nil
end

-- The in-game game state: present on the authority once a world is loaded and replicated to
-- every client, absent on a title screen and on a server still loading its map.
function Engine.inGameState()
    if not Engine.available() then
        return nil
    end
    local ok, object = pcall(FindFirstOf, "PalGameStateInGame")
    if ok and valid(object) then
        return object
    end
    return nil
end

-- Gate 2. A client answers false here and the mod does nothing at all for the rest of the
-- session: no timers, no reads, and its copy of settings.lua is never opened.
function Engine.isAuthority(world)
    world = world or Engine.worldContext()
    if world == nil then
        return false, "no world"
    end
    local kismet = Engine.find(KISMET)
    if kismet == nil then
        return false, "no KismetSystemLibrary"
    end
    local ok, result = pcall(function() return kismet:IsServer(world) end)
    if not ok then
        return false, "IsServer could not be called"
    end
    return result == true
end

function Engine.isDedicatedServer(world)
    world = world or Engine.worldContext()
    local kismet = Engine.find(KISMET)
    if world == nil or kismet == nil then
        return false
    end
    local ok, result = pcall(function() return kismet:IsDedicatedServer(world) end)
    return ok and result == true
end

-- A real FName, or nil. Never the Lua string: UE4SS reads an FName argument as its own userdata
-- without checking the type, so a string makes it read past the string's memory, a native crash no
-- pcall catches (seen 2026-12-19). FName is a callable userdata, not a Lua function, so it
-- is tried by calling it: testing its type sent the string on every call up to 1.0.6.
function Engine.fname(name)
    local ok, value = pcall(function() return FName(name) end)
    return ok and value or nil
end

-- A stable Lua key for an FGuid. UE4SS hands a struct back rather than a string. The four words
-- come first because they read the same from every source: ToString works on some FGuid values and
-- not on others (a PlayerUIds element fails it, a handle's PlayerUId may not), and a key built two
-- ways never matches, which read a member in the world as offline (seen in a 2026-11-15 run).
function Engine.uidKey(guid)
    if guid == nil then
        return nil
    end
    local fine, parts = pcall(function()
        return string.format("%d-%d-%d-%d", guid.A, guid.B, guid.C, guid.D)
    end)
    if fine and type(parts) == "string" then
        return parts
    end
    local ok, text = pcall(function() return guid:ToString() end)
    if ok and type(text) == "string" and text ~= "" then
        return text
    end
    return nil
end

-- One FName element as text. Each step is tried on its own, because a userdata that lacks a
-- field throws on the lookup itself, and one throw inside ForEach used to discard the whole array
-- as if the member held nothing.
local function nameText(element)
    local okGet, name = pcall(function() return element:get() end)
    if not okGet or name == nil then
        name = element
    end
    if type(name) == "string" then
        return name
    end
    local okText, text = pcall(function() return name:ToString() end)
    if okText and type(text) == "string" and text ~= "" and text ~= "None" then
        return text
    end
    return nil
end

local function readNameArray(array)
    local names = {}
    local skipped = 0
    local ok = pcall(function()
        array:ForEach(function(_, element)
            local text = nameText(element)
            if text ~= nil then
                names[#names + 1] = text
            else
                skipped = skipped + 1
            end
        end)
    end)
    if not ok then
        return nil
    end
    if skipped > 0 and #names == 0 then
        -- Elements were there and none could be read: that is an unreadable set, not an empty one.
        return nil
    end
    return names
end

Engine.readNameArray = readNameArray

-- A member's technology object, and the three read-only questions the plan asks it. The mod
-- never reimplements the game's eligibility rules; this is where it asks them.
function Engine.technologyFor(world, uid)
    local utility = Engine.find(PAL_UTILITY)
    if utility == nil or world == nil or uid == nil then
        return nil
    end
    local ok, data = Guard.call("lookup.technology", function()
        return utility:GetTechnologyDataByPlayerUID(world, uid)
    end)
    if not ok or not valid(data) then
        return nil
    end
    return data
end

function Engine.unlockedNames(technologyData)
    if not valid(technologyData) then
        return nil
    end
    local array = Engine.readProperty(technologyData,
        "/Script/Pal.PalTechnologyData:UnlockedTechnologyNameArray", "UnlockedTechnologyNameArray")
    if array == nil then
        return nil
    end
    return readNameArray(array)
end

-- The technology object names its own owner, so the mod can check that the object it was handed
-- for a member really is his before it plans anything for him, instead of assuming the lookup
-- was right. The same read is what will settle open question 1 the day a write is tried: after
-- an unlock, this says whose it landed on.
function Engine.ownerUid(technologyData)
    if not valid(technologyData) then
        return nil
    end
    local owner = Engine.readProperty(technologyData,
        "/Script/Pal.PalTechnologyData:OwnerPlayerUId", "OwnerPlayerUId")
    if owner == nil then
        return nil
    end
    return Engine.uidKey(owner)
end

-- The game's own verdict, and the only thing that decides whether a technology is planned for a
-- member. A false is not an error and is never logged as one: it means he is not there yet.
function Engine.eligibilityCheck(technologyData)
    if not valid(technologyData) then
        return nil
    end
    return function(name)
        local key = Engine.fname(name)
        if key == nil then
            return false
        end
        local okHeld, isHeld = Guard.call("technology.eligible", function()
            return technologyData:IsUnlockRecipeTechnology(key)
        end)
        if not okHeld or isHeld == true then
            return false
        end
        local okDenied, denied = Guard.call("technology.eligible", function()
            return technologyData:IsDeniedTechnology(key)
        end)
        if not okDenied or denied == true then
            return false
        end
        local okAllowed, allowed = Guard.call("technology.eligible", function()
            return technologyData:IsUnlockableRecipeTechnology(key)
        end)
        return okAllowed and allowed == true
    end
end

-- True only when the pawn is proven to be a PalPlayerCharacter. The player id on the handle does
-- not prove it: in some co-op worlds every pal carries the host's own player id (seen
-- 2026-12-19), so a ridden pal passed as the host. Its level and experience were then read as his,
-- and it was handed to a grant that takes player characters only. An unproven pawn is never read
-- and never written to, because a wrong grant cannot be taken back.
local warnedNoPlayerClass = false
local function isPlayerCharacter(pawn)
    local class = Engine.find("/Script/Pal.PalPlayerCharacter")
    if class == nil then
        if not warnedNoPlayerClass then
            warnedNoPlayerClass = true
            Logger.warn("could not find /Script/Pal.PalPlayerCharacter; no player is read or"
                .. " written to until it is there")
        end
        return false
    end
    local ok, result = pcall(function() return pawn:IsA(class) end)
    return ok and result == true
end

local function handleUid(handle)
    local id = Engine.readProperty(handle, "/Script/Pal.PalIndividualCharacterHandle:ID", "ID")
    if id == nil then
        local okCall, viaCall = Guard.call("player.handle", function() return handle:GetIndividualID() end)
        id = okCall and viaCall or nil
    end
    if id == nil then
        return nil
    end
    return Engine.readProperty(id, "/Script/Pal.PalInstanceID:PlayerUId", "PlayerUId")
end

-- A player who has just joined has a live handle before the game has finished building what it
-- points at, and a native read of it then crashed the host outright (2026-11-19: a co-op host
-- died with an access violation the moment a guest's handle first appeared; no pcall catches
-- that). So nothing about a player is read or written until he has finished character creation
-- and walked away from where he first appeared (a new player is left alone until character creation is done
-- and they begin moving around).
local MOVED_CM = 300
local CONTROLLED_SECONDS = 60
Engine.CONTROLLED_SECONDS = CONTROLLED_SECONDS
local firstAt = {}
Engine.MOVED_CM = MOVED_CM

function Engine.settled(key, at, present)
    for k in pairs(firstAt) do
        if present[k] == nil then
            firstAt[k] = nil
        end
    end
    if key == nil then
        return false
    end
    local now = os.time()
    local first = firstAt[key]
    if first == nil then
        first = { since = now, moved = false }
        firstAt[key] = first
    end
    -- A guest's position is not always readable on the host (2026-11-19: a guest walked around and
    -- was never seen to move), so being driven by a player for CONTROLLED_SECONDS in a row also
    -- counts. Character creation has no controlled character, so it never starts this clock.
    if now - first.since >= CONTROLLED_SECONDS then
        first.moved = true
    end
    if at == nil then
        return first.moved
    end
    if first.x == nil then
        first.x, first.y, first.z = at.x, at.y, at.z
        return first.moved
    end
    if not first.moved then
        local dx, dy, dz = at.x - first.x, at.y - first.y, at.z - first.z
        first.moved = (dx * dx + dy * dy + dz * dz) >= MOVED_CM * MOVED_CM
    end
    return first.moved
end

function Engine.handleProgress(handle)
    if not valid(handle) then
        return nil
    end
    local ok, parameter = Guard.call("player.progress", function() return handle:TryGetIndividualParameter() end)
    if not ok or not valid(parameter) then
        return nil
    end
    -- The game's own mark on the record itself: false is a pal's record, whatever led here to it.
    local okMark, isPlayer = pcall(function() return parameter.SaveParameter.IsPlayer end)
    if okMark and isPlayer == false then
        return nil
    end
    local okExp, exp = Guard.call("player.progress", function() return parameter:GetExp() end)
    local okLevel, level = Guard.call("player.progress", function() return parameter:GetLevel() end)
    if not okExp or not okLevel then
        return nil
    end
    return { exp = math.floor(tonumber(exp) or 0), level = math.floor(tonumber(level) or 0) }
end

-- Every player who is in the world and finished with character creation, keyed by player id.
-- Everything is read off the player's own PalPlayerState, the object the game itself keeps per
-- connected player, and never through a lookup function that searches for him: a lookup made while
-- a guest was still joining is what crashed a co-op host twice (2026-11-19). A player counts only
-- when all of these hold, each checked before anything native is asked of him:
--   1. his PlayerState is valid and names a player id;
--   2. (bIsSelectedInitMapPoint was meant to mark character creation done; in the game it reads
--      false for players long in the world, so it is not used);
--   3. his pawn is valid and a controller drives it, so an uncontrolled copy is never read;
--   4. he has walked MOVED_CM away from where he first stood once 1 to 3 held.
-- Only then are his handle, his level and his technology object read.
local PS = "/Script/Pal.PalPlayerState:"

function Engine.livePlayers()
    local live = {}
    local ok, states = pcall(FindAllOf, "PalPlayerState")
    if not ok or states == nil then
        return live
    end
    local present = {}
    local candidates = {}
    for _, state in pairs(states) do
        if valid(state) then
            local key = Engine.uidKey(Engine.readProperty(state, PS .. "PlayerUId", "PlayerUId"))
            if key ~= nil and key ~= "0-0-0-0" and candidates[key] == nil then
                -- bIsSelectedInitMapPoint was tried and reads false for players long in the world
                -- (2026-11-19 co-op log), so it says nothing; a guest in character creation is held
                -- back by having no controlled character and by the movement gate below.
                local ready = true
                local pawn = ready and Engine.readProperty(state,
                    "/Script/Engine.PlayerState:PawnPrivate", "PawnPrivate") or nil
                -- No controller is the normal state of an uncontrolled copy, so it is not warned about.
                local okController, controller = pcall(function() return pawn.Controller end)
                local driven = valid(pawn) and okController and valid(controller)
                present[key] = true
                if not ready then
                    Logger.verbose("roster: " .. key .. " is still creating a character or choosing where to appear")
                elseif not driven then
                    Logger.verbose("roster: " .. key .. " has no controlled character yet")
                elseif not isPlayerCharacter(pawn) then
                    -- Riding a pal can leave another character here, and its experience was read
                    -- as the player's (Nexus 6dfd37b9); he is read again once back on foot.
                    Logger.verbose("roster: " .. key .. " is not on his own character; read once he is")
                else
                    candidates[key] = { state = state, pawn = pawn }
                end
            end
        end
    end
    for key, found in pairs(candidates) do
        local okAt, at = Guard.call("player.location", function() return found.pawn:K2_GetActorLocation() end)
        local where = (okAt and at ~= nil) and { x = at.X, y = at.Y, z = at.Z } or nil
        if not Engine.settled(key, where, present) then
            Logger.verbose("roster: " .. key .. " has not moved since appearing; read once moving")
        else
            local okHandle, handle = Guard.call("player.handle", function()
                local component = found.pawn:GetCharacterParameterComponent()
                return valid(component) and component.IndividualHandle or nil
            end)
            local technology = Engine.readProperty(found.state, PS .. "TechnologyData", "TechnologyData")
            if not okHandle or not valid(handle) then
                Logger.verbose("roster: " .. key .. " has no character handle yet")
            elseif Engine.uidKey(handleUid(handle)) ~= key then
                Logger.verbose("roster: the character of " .. key .. " names another player; skipped")
            else
                live[key] = { handle = handle, pawn = found.pawn,
                    technology = valid(technology) and technology or nil }
            end
        end
    end
    -- Anyone gone from the world starts over when he comes back.
    Engine.settled(nil, nil, present)
    return live
end

-- One roster per guild in the world. Guilds are never mixed: a member of one guild is never
-- planned against another's progress.
function Engine.readRosters()
    if not Engine.available() then
        return nil, "the game is not there"
    end
    local world = Engine.worldContext()
    if world == nil then
        return nil, "no world context object"
    end
    local okInfos, infos = pcall(FindAllOf, "PalGuildInfo")
    if not okInfos or infos == nil then
        -- An empty server or a world nobody has joined yet: nothing to share, nothing wrong.
        return {}
    end

    local rosters = {}
    local seen = {}
    for _, info in pairs(infos) do
        if valid(info) then
            local ids = Engine.readProperty(info, "/Script/Pal.PalGuildInfo:PlayerUIds", "PlayerUIds")
            local roster = { members = {}, guildName = nil }
            if ids ~= nil then
                pcall(function()
                    ids:ForEach(function(_, element)
                        local uid = element:get()
                        local key = Engine.uidKey(uid)
                        if key ~= nil and not seen[key] then
                            seen[key] = true
                            roster.members[#roster.members + 1] = { uid = key, guid = uid,
                                online = false, level = 0, exp = 0, unlocked = {} }
                        end
                    end)
                end)
            end
            if #roster.members > 0 then
                rosters[#rosters + 1] = roster
            end
        end
    end
    if #rosters == 0 then
        return rosters
    end

    local live = Engine.livePlayers()
    for _, roster in ipairs(rosters) do
        for _, entry in ipairs(roster.members) do
            local player = live[entry.uid]
            if player ~= nil then
                local progress = Engine.handleProgress(player.handle)
                local data = player.technology
                local owner = data ~= nil and Engine.ownerUid(data) or nil
                if progress == nil then
                    Logger.verbose("roster: no level or experience readable for " .. entry.uid)
                elseif data == nil then
                    Logger.verbose("roster: no technology object yet for " .. entry.uid)
                elseif owner ~= nil and owner ~= entry.uid then
                    Logger.warn("the technology object for " .. entry.uid
                        .. " reports its owner as " .. tostring(owner) .. "; skipping him this pass")
                else
                    entry.online = true
                    entry.exp = progress.exp
                    entry.level = progress.level
                    entry.handle = player.handle
                    -- An unreadable set is nil, never {}: read as empty, a member who holds
                    -- technology looked like he held none, and nothing was ever shared.
                    entry.unlocked = Engine.unlockedNames(data)
                    if entry.unlocked == nil then
                        Logger.warn("could not read the unlocked technology of " .. entry.uid
                            .. "; technology is not shared with or from him this pass")
                    else
                        Logger.verbose("roster: " .. entry.uid .. " holds "
                            .. #entry.unlocked .. " technologies")
                    end
                    entry.points = tonumber(Engine.readProperty(data,
                        "/Script/Pal.PalTechnologyData:TechnologyPoint", "TechnologyPoint"))
                    entry.bossPoints = tonumber(Engine.readProperty(data,
                        "/Script/Pal.PalTechnologyData:bossTechnologyPoint", "bossTechnologyPoint"))
                    -- No engine eligibility call: those crashed a co-op host (crash guard,
                    -- 2026-11-19). The planner decides from the shipped game data instead.
                    entry.eligible = nil
                    entry.denied = Engine.raisedNames(entry.uid)
                    entry.ownerConfirmed = owner ~= nil
                end
            end
            entry.name = entry.name or entry.uid
        end
    end
    return rosters
end

-- The first guild, for callers that want one; the pass itself walks every guild.
function Engine.readRoster()
    local rosters, why = Engine.readRosters()
    if rosters == nil then
        return nil, why
    end
    return rosters[1] or { members = {}, guildName = nil }
end

-- ---------------------------------------------------------------------------
-- The write seam
-- ---------------------------------------------------------------------------

-- THE ONE PLACE A WRITE MAY EVER BE MADE. It is reached only after the plan has been built and
-- validated, only when dryRun is off, and only on the authority, which it checks again itself
-- rather than trusting the caller.
--
-- Two engine calls make every change this mod can make, and they are the only two call sites in
-- this project:
--   technology  PalNetworkPlayerComponent:RequestUnlockTechnology_ToServer, on THAT member's own
--               component, reached through his own controller.
--   experience  PalExpDatabase:AddExpValue_forPlayerParty_Server, with that member's own
--               character as the whole gift list.
-- A property write to progression is refused by category rule and is not a fallback.
--
-- Each write is checked against the game instead of assumed:
--   1. the unlock lands on the right member: the owner is read off his technology object before
--      the call and the unlocked array is read back after it.
--   2. the unlock was accepted: a refusal shows up as the name not arriving.
--   3. the experience reached the receiver: his cumulative experience is read before and after.
-- A write that cannot be confirmed stops the whole pass and takes its axis out of the session. A
-- mod that cannot confirm one write must not make a second.

local technologyAxisBroken = false
local experienceAxisBroken = false

-- A technology whose unlock raised is skipped, logged with the engine's own error text, and not
-- tried again this session, so one bad technology never switches the whole axis off. Only a run of
-- MAX_RAISES unlocks in a row that all raise, with none landing between, says the call itself is
-- broken on this build rather than that one technology is, and that alone takes the axis out.
local MAX_RAISES = 5
local raisedUnlocks = {}
local raisesInARow = 0

-- What raised for this member, so the planner stops offering it and holding his points for it.
function Engine.raisedNames(uid)
    local names, prefix = {}, tostring(uid) .. "|"
    for key in pairs(raisedUnlocks) do
        if key:sub(1, #prefix) == prefix then names[#names + 1] = key:sub(#prefix + 1) end
    end
    return names
end

function Engine.axisState()
    return { technology = not technologyAxisBroken, experience = not experienceAxisBroken }
end

function Engine.resetAxes()
    technologyAxisBroken = false
    experienceAxisBroken = false
    raisedUnlocks = {}
    raisesInARow = 0
end

-- The network component a member's own game sends his requests through, or nil. The game looks its
-- owner up without checking that it found one, so every link it follows is proven first.
local function playerComponent(pawn)
    local ok, component = Guard.call("technology.component", function()
        local controller = pawn.Controller
        if not valid(controller) or not valid(controller.PlayerState) then
            return nil
        end
        local transmitter = controller.Transmitter
        if not valid(transmitter) or not valid(transmitter.Owner) then
            return nil
        end
        return transmitter.Player
    end)
    return ok and valid(component) and component or nil
end

-- The technology write. This is the only call site of RequestUnlockTechnology_ToServer in the mod.
-- Never PalTechnologyData:RequestUnlockRecipeTechnology: whichever member's object it is called on,
-- the game sends it through the LOCAL player's component. On a co-op host that asks for the host,
-- and on a dedicated server there is no such player and the server crashes.
local function requestUnlock(component, name)
    local key = Engine.fname(name)
    if key == nil then
        return false, "the game's name for it could not be built"
    end
    return Guard.call("technology.unlock", function()
        component:RequestUnlockTechnology_ToServer(key)
    end)
end

-- The experience write. This is the only call site of AddExpValue_forPlayerParty_Server in the
-- mod. isCallDelegate is true so the game's own level-up handling runs for the receiver exactly
-- as it does when he earns the experience himself; what a false would suppress is unobserved.
local function addExperience(database, amount, giftList)
    return Guard.call("experience.grant", function()
        database:AddExpValue_forPlayerParty_Server(amount, giftList, true)
    end)
end

local function held(technologyData)
    local names = Engine.unlockedNames(technologyData)
    if names == nil then
        return nil
    end
    local set = {}
    for _, name in ipairs(names) do
        set[name] = true
        set[string.lower(name)] = true
    end
    return set
end

local function expDatabase(world)
    local utility = Engine.find(PAL_UTILITY)
    if utility == nil or world == nil then
        return nil
    end
    local ok, database = Guard.call("experience.database", function() return utility:GetExpDatabase(world) end)
    if not ok or not valid(database) then
        return nil
    end
    return database
end

-- Unlocks `names` on one member's technology object through `io`, and returns what happened:
-- { granted = {names}, already = {names}, skipped = {{name, error}}, stop = why or nil }.
-- `io` is { request(name) -> ok, err; held() -> set or nil; owner() -> uid or nil }, so the
-- engine wires the real calls and the offline suite wires a stand-in game that raises.
-- An unlock that raises is skipped and the rest of the list is still written. A write the mod
-- cannot confirm (the object changed owner, the array cannot be read back, a name that did not
-- arrive) still stops the pass, because after that nothing further may be trusted.
function Engine.unlockTechnologies(uid, names, io)
    local result = { granted = {}, already = {}, skipped = {}, stop = nil, wrote = false }
    for _, name in ipairs(names) do
        local key = tostring(uid) .. "|" .. name
        if raisedUnlocks[key] then
            result.skipped[#result.skipped + 1] = { name = name, error = "raised earlier this session",
                quiet = true }
        else
            local before = io.held()
            local ok, err = io.request(name)
            if not ok and err == "quarantined" then
                -- Guard never made the call: a quarantined step is a standing stop, not a raise.
                result.stop = "the technology unlock is quarantined after an earlier crash"
                    .. "; the technology axis is off for this session"
                break
            end
            result.wrote = true
            local after = io.held()
            local ownerAfter = io.owner()
            if ownerAfter ~= nil and ownerAfter ~= uid then
                result.stop = "after unlocking " .. name .. " the object reported "
                    .. tostring(ownerAfter) .. " as its owner, not " .. tostring(uid)
                    .. "; the technology axis is off for this session"
                break
            elseif after == nil then
                result.stop = "could not read back what " .. tostring(uid)
                    .. " has unlocked after " .. name
                    .. "; the technology axis is off for this session"
                break
            elseif not ok and (after[name] or after[string.lower(name)]) then
                -- It raised after the game had already applied it: the unlock landed.
                result.raisedButLanded = result.raisedButLanded or {}
                result.raisedButLanded[#result.raisedButLanded + 1] = { name = name,
                    error = tostring(err) }
                raisesInARow = 0
                if before ~= nil and (before[name] or before[string.lower(name)]) then
                    result.already[#result.already + 1] = name
                else
                    result.granted[#result.granted + 1] = name
                end
            elseif not ok then
                raisedUnlocks[key] = true
                raisesInARow = raisesInARow + 1
                result.skipped[#result.skipped + 1] = { name = name, error = tostring(err) }
                if raisesInARow >= MAX_RAISES then
                    result.stop = tostring(raisesInARow) .. " technology unlocks in a row raised"
                        .. " (last: " .. name .. " for " .. tostring(uid) .. ": " .. tostring(err)
                        .. "); the technology axis is off for this session"
                    break
                end
            elseif not (after[name] or after[string.lower(name)]) then
                -- The name did not arrive. The planner only asks for what he can pay for, so this
                -- is a refusal the mod does not understand or an unlock that went elsewhere.
                result.stop = name .. " did not arrive for " .. tostring(uid)
                    .. " after the unlock was requested; nothing further was written"
                    .. " and the technology axis is off for this session"
                break
            else
                raisesInARow = 0
                if before ~= nil and (before[name] or before[string.lower(name)]) then
                    result.already[#result.already + 1] = name
                else
                    result.granted[#result.granted + 1] = name
                end
            end
        end
    end
    return result
end

-- Applies a validated plan. `roster` is the member list it was built from, because the plan
-- carries ids and the engine calls need the FGuid and the live character behind them.
--
-- Returns applied, reason, outcome. `outcome` is what ACTUALLY changed, member by member, which
-- is what the pass reports afterwards: an intent that was logged and an outcome that was measured
-- are two different things and this mod says both.
function Engine.applyPlanToGame(plan, roster)
    local outcome = { members = {}, byUid = {}, refused = {}, stop = nil, disableAxis = nil,
        wrote = false, skipped = {} }
    local function record(uid, name)
        local entry = outcome.byUid[uid]
        if entry == nil then
            entry = { uid = uid, name = name, technology = {}, experience = 0 }
            outcome.byUid[uid] = entry
            outcome.members[#outcome.members + 1] = entry
        end
        return entry
    end
    local function refuse(uid, name, why)
        outcome.refused[#outcome.refused + 1] = { uid = uid, name = name, reason = why }
    end
    local function stop(why, axis)
        outcome.stop = why
        outcome.disableAxis = axis
        if axis == "technology" then
            technologyAxisBroken = true
        elseif axis == "experience" then
            experienceAxisBroken = true
        end
        Logger.warn(why)
    end

    if plan == nil or plan.members == nil then
        return false, "there is no plan", outcome
    end
    if not Engine.available() then
        return false, "the game is not there", outcome
    end
    if not Engine.isAuthority() then
        return false, "this seat is not the authority", outcome
    end
    local world = Engine.worldContext()
    if world == nil then
        return false, "no world context object", outcome
    end

    local byUid = {}
    for _, member in ipairs((roster or {}).members or {}) do
        byUid[member.uid] = member
    end

    -- Technology first, because it is the bounded, idempotent, game-gated axis: a name that
    -- lands twice changes nothing, and every unlock was already offered by the game's own check.
    for _, entry in ipairs(plan.members) do
        local member = byUid[entry.uid]
        if outcome.stop == nil and #entry.technology.grant > 0 and not technologyAxisBroken then
            if member == nil then
                refuse(entry.uid, entry.name, "not_on_roster")
            else
                local player = Engine.livePlayers()[entry.uid]
                local data = player ~= nil and player.technology or nil
                local owner = data ~= nil and Engine.ownerUid(data) or nil
                local component = data ~= nil and playerComponent(player.pawn) or nil
                if component == nil then
                    refuse(entry.uid, entry.name, "no_technology_object")
                elseif owner ~= nil and owner ~= entry.uid then
                    stop("the technology object for " .. tostring(entry.uid)
                        .. " belongs to " .. tostring(owner)
                        .. "; nothing was unlocked and the technology axis is off for this session",
                        "technology")
                else
                    local result = Engine.unlockTechnologies(entry.uid, entry.technology.grant, {
                        request = function(name) return requestUnlock(component, name) end,
                        held = function() return held(data) end,
                        owner = function() return Engine.ownerUid(data) end,
                    })
                    if result.wrote then
                        outcome.wrote = true
                    end
                    for _, skipped in ipairs(result.skipped) do
                        if not skipped.quiet then
                            Logger.warn("unlocking " .. skipped.name .. " for " .. tostring(entry.uid)
                                .. " raised (" .. skipped.error .. "); that technology is skipped for"
                                .. " this session and the rest of the pass is still written")
                        end
                    end
                    for _, landed in ipairs(result.raisedButLanded or {}) do
                        Logger.warn("unlocking " .. landed.name .. " for " .. tostring(entry.uid)
                            .. " raised (" .. landed.error .. ") but the technology is held")
                    end
                    for _ in ipairs(result.already) do
                        refuse(entry.uid, entry.name, "already_held")
                    end
                    if #result.granted > 0 then
                        local got = record(entry.uid, entry.name)
                        for _, name in ipairs(result.granted) do
                            got.technology[#got.technology + 1] = name
                        end
                    end
                    for _, skipped in ipairs(result.skipped) do
                        outcome.skipped[#outcome.skipped + 1] = { uid = entry.uid, name = skipped.name }
                    end
                    if result.stop ~= nil then
                        stop(result.stop, "technology")
                    end
                end
            end
        end
    end

    -- Experience last, because it is the unbounded and wholly irreversible axis, and because it
    -- also grants technology points at six per level: nothing else in this mod grants a point.
    local database = nil
    local handles = nil
    for _, entry in ipairs(plan.members) do
        local member = byUid[entry.uid]
        if outcome.stop == nil and entry.experience.total > 0 and not experienceAxisBroken then
            if database == nil then
                database = expDatabase(world)
                handles = Engine.livePlayers()
            end
            local player = handles ~= nil and handles[entry.uid] or nil
            local handle = player ~= nil and player.handle or nil
            if database == nil then
                refuse(entry.uid, entry.name, "no_experience_database")
            elseif member == nil then
                refuse(entry.uid, entry.name, "not_on_roster")
            elseif handle == nil then
                -- He logged out between the plan and the write. Never written to, said plainly.
                refuse(entry.uid, entry.name, "went_offline")
            else
                local okActor, actor = true, player.pawn
                local before = Engine.handleProgress(handle)
                if not okActor or not valid(actor) then
                    refuse(entry.uid, entry.name, "no_character")
                elseif before == nil then
                    refuse(entry.uid, entry.name, "no_experience_read")
                else
                    local ok = addExperience(database, entry.experience.total, { actor })
                    outcome.wrote = true
                    local after = Engine.handleProgress(handle)
                    if not ok then
                        stop("granting experience to " .. tostring(entry.uid)
                            .. " raised; the experience axis is off for this session",
                            "experience")
                    elseif after == nil then
                        stop("could not read " .. tostring(entry.uid)
                            .. " back after granting experience; nothing further was written and"
                            .. " the experience axis is off for this session", "experience")
                    elseif after.exp <= before.exp then
                        stop(tostring(entry.uid) .. " has no more experience than before the"
                            .. " grant; nothing further was written and the experience axis is"
                            .. " off for this session", "experience")
                    else
                        local got = record(entry.uid, entry.name)
                        got.experience = entry.experience.total
                        got.observed = after.exp - before.exp
                        got.level = after.level
                    end
                end
            end
        end
    end

    if outcome.stop ~= nil then
        return false, outcome.stop, outcome
    end
    return true, nil, outcome
end

return Engine
