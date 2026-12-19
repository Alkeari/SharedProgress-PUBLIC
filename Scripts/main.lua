-- Shared Progress: shares technology unlocks, experience and level across a guild.
--
-- This file is wiring only. It resolves the symbols, decides whether this seat is the authority,
-- loads the settings and starts the pass loop; every decision is in planner.lua and sync.lua,
-- and everything that touches the game is in engine.lua.
--
-- The mod ships with dryRun on: it reads, it plans, it writes out exactly what it would do, and
-- it writes nothing. Nothing it could write can be undone, so that is the honest default.

local Logger = require("logger")
local LiveCfg = require("livecfg")
local Technology = require("technology")
local ExpTable = require("exptable")
local Engine = require("engine")
local Guard = require("guard")
local Sync = require("sync")
local I18n = require("i18n")
local FsUtil = require("fsutil")

-- Quoted in every bug report, so it has to be the version that shipped: the offline suite fails
-- when this and Info.json disagree.
local MOD_VERSION = "1.1.0"

local SETTINGS_FILE = "settings.lua"
local TICK_MS = 1000

local startOnAuthority

local function boot()
    Logger.info("Shared Progress " .. MOD_VERSION .. " loading")

    -- The crash guard: if the last session died inside one of this mod's native calls, that kind
    -- of call is named here and never made again by this version.
    local crashed = Guard.load(MOD_VERSION)
    if crashed ~= nil then
        Logger.warn("the last session ended inside this mod's call '" .. crashed
            .. "'; that call is switched off for this version so it can never end a session again")
    end
    for _, step in ipairs(Guard.list()) do
        Logger.warn("switched off after a crash: " .. step)
    end

    -- Gate 1: the symbols, resolved by name. Only the two class default objects every call goes
    -- through can stop the mod, because a path lookup that returns nil is not proof a symbol is
    -- gone. They are asked once a game world exists, never at load: on 2026-11-19 a co-op host
    -- loaded the mod before Default__PalUtility existed and 1.0.0 turned itself off for the session.
    local symbolsChecked = false
    local function checkSymbols()
        local resolved, required, optional = Engine.resolveSymbols()
        if not resolved then
            Logger.warn("disabled: " .. tostring(required[1] or "the game")
                .. " was not found on this game build"
                .. (#required > 1 and (" (and " .. (#required - 1) .. " more)") or ""))
            return false
        end
        for _, path in ipairs(optional) do
            Logger.warn("did not resolve by path: " .. path .. "; its reads are guarded and will"
                .. " report if they come back empty")
        end
        return true
    end

    -- Gate 2: this mod changes shared, persisted, player-owned progression, so it runs only
    -- where the world's authority lives. That cannot be asked at load: no game world exists yet,
    -- so a dedicated server answers no and a title screen answers yes. The question waits for the
    -- in-game game state, which exists on the authority and replicates to every client, and is
    -- asked again before every pass. A client never reads its own copy of the settings.
    local seatLogged = false
    local settingsLocalized = false
    local decided = false
    local waiting = pcall(LoopAsync, 2000, function()
        ExecuteInGameThread(function()
            if decided then
                return
            end
            local gameState = Engine.inGameState()
            if gameState == nil then
                return
            end
            if not symbolsChecked then
                symbolsChecked = true
                if not checkSymbols() then
                    decided = true
                    return
                end
            end
            if not settingsLocalized then
                -- Every seat, since a player on a client reads the file too. The language is
                -- known only once a world exists, and this runs before the settings are read.
                settingsLocalized = true
                I18n.refresh()
                local swapped = LiveCfg.localize(LiveCfg.resolve(SETTINGS_FILE),
                    FsUtil.join(I18n.languageDirectory(), "settings"), I18n.candidates(I18n.language))
                if swapped ~= nil then
                    Logger.info("settings.lua was untouched; replaced it with the " .. swapped .. " copy")
                end
            end
            if Engine.isAuthority(gameState) then
                decided = true
                local ok, err = pcall(startOnAuthority)
                if not ok then
                    Logger.warn("disabled: " .. tostring(err))
                end
            elseif not seatLogged then
                seatLogged = true
                Logger.info("client seat; the host runs the sync")
            end
        end)
        return decided
    end)
    if not waiting then
        Logger.warn("disabled: the authority check could not be started")
    end
end

startOnAuthority = function()
    I18n.refresh()

    local catalog, catalogError = Technology.load()
    if catalog == nil then
        Logger.warn("disabled: TechnologyReference.tsv " .. tostring(catalogError))
        return
    end
    local curve, curveError = ExpTable.load()
    if curve == nil then
        Logger.warn("disabled: ExpTable.tsv " .. tostring(curveError))
        return
    end

    local state = Sync.new({
        engine = Engine,
        catalog = catalog,
        curve = curve,
        logger = Logger,
        translate = I18n.t,
        displayName = function(name) return catalog:displayNameOf(name) end,
    })

    local settingsPath = LiveCfg.resolve(SETTINGS_FILE)
    local text = LiveCfg.read(settingsPath)
    local parsed = text ~= nil and LiveCfg.parse(text, settingsPath) or nil
    if parsed == nil then
        Logger.warn("settings.lua could not be read; every default stands, and dry run is one")
    end
    Sync.applySettings(state, parsed)

    local watcher = LiveCfg.new({
        path = settingsPath,
        initialText = text,
        onChange = function(edited)
            -- The watch loop runs off the game thread, so applying an edit hops back onto it.
            ExecuteInGameThread(function()
                Sync.applySettings(state, edited)
                Logger.info("settings.lua reloaded")
            end)
        end,
        onError = function(message) Logger.warn(message) end,
    })
    LiveCfg.run(watcher, function() return state.settings.syncIntervalSeconds end)

    Logger.info(Engine.isDedicatedServer() and "running on a dedicated server"
        or "running on the authority")
    if state.settings.dryRun == "on" then
        Logger.info("dry run is ON: this session plans and logs, and writes nothing")
    else
        -- A warning rather than a note, so it survives quiet logging. Nothing this mod writes can
        -- be undone, and this is the line that says the writing has been switched on.
        Logger.warn("dry run is OFF: this session applies its plan to real player progression,"
            .. " and nothing it writes can be undone")
    end

    -- The pass loop. Nothing inside a LoopAsync body may touch a UObject, so the body only
    -- counts seconds and hands the pass itself to the game thread.
    local elapsed = 0
    local started = pcall(LoopAsync, TICK_MS, function()
        if state.disabled then
            return true
        end
        elapsed = elapsed + TICK_MS / 1000
        if elapsed < (state.settings.syncIntervalSeconds or 5) then
            return false
        end
        elapsed = 0
        ExecuteInGameThread(function()
            if not Engine.isAuthority(Engine.inGameState()) then
                return
            end
            local ok, err = pcall(Sync.pass, state)
            Guard.idle()
            if not ok then
                Logger.warn("a pass ended early: " .. tostring(err))
            end
        end)
        return false
    end)
    if not started then
        Logger.warn("disabled: the pass loop could not be started")
    end
end

local ok, err = pcall(boot)
if not ok then
    Logger.warn("disabled: " .. tostring(err))
end
