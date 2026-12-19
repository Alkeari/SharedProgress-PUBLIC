-- One pass, from end to end, with the engine held at arm's length.
--
-- Everything that decides is here or in planner.lua; everything that touches the game is behind
-- the `engine` handed in. That is what lets the offline suite drive whole passes, including the
-- ones that go wrong, without a running game.
--
-- The four gates the design puts before any write, in order:
--   1. symbols   engine.resolveSymbols, at boot, in main.lua. A missing one self-disables.
--   2. authority engine.isAuthority, at boot, in main.lua. A client never reaches this file.
--   3. plan      a whole plan is built and validated before the first write; a validation
--                failure discards the WHOLE pass and leaves the ledger where it was.
--   4. execution a write that fails stops the pass; three failed passes in a row self-disable
--                the mod for the session.
--
-- dryRun is the fifth, and the one a cautious host actually uses: every gate runs, the plan is
-- built and read out in full, and nothing is written.

local Ledger = require("ledger")
local Planner = require("planner")
local SettingsDef = require("settingsdef")

local Sync = {}

local FAILURES_BEFORE_DISABLE = 3

function Sync.new(deps)
    return setmetatable({
        engine = deps.engine,
        catalog = deps.catalog,
        curve = deps.curve,
        logger = deps.logger,
        translate = deps.translate,
        displayName = deps.displayName,
        ledger = Ledger.new(),
        settings = SettingsDef.defaults(),
        failures = 0,
        passes = 0,
        disabled = false,
        -- An axis taken out by a write that could not be confirmed. It stays out for the rest of
        -- the session and no setting turns it back on; only a relaunch does, deliberately, after
        -- somebody has read why.
        axisOff = {},
    }, { __index = Sync })
end

-- The settings actually in force, which is what the host asked for minus any axis a failed write
-- took out of this session.
function Sync.effectiveSettings(state)
    if state.axisOff.technology == nil and state.axisOff.experience == nil then
        return state.settings
    end
    local effective = {}
    for key, value in pairs(state.settings) do
        effective[key] = value
    end
    if state.axisOff.technology then
        effective.shareTechnology = "off"
    end
    if state.axisOff.experience then
        effective.shareExperience = "off"
        effective.shareLevel = "off"
    end
    return effective
end

-- A settings edit, from the file at boot or from the watcher later. Every problem is named on
-- its own line and the default for that entry stands.
function Sync.applySettings(state, raw)
    local resolved, problems = SettingsDef.normalize(raw)
    state.settings = resolved
    for _, problem in ipairs(problems) do
        state.logger.warn(problem)
    end
    state.logger.setLevel(resolved.logging)
    return resolved, problems
end

function Sync.disable(state, why)
    if not state.disabled then
        state.disabled = true
        state.logger.warn("disabled for this session: " .. tostring(why))
    end
    return state.disabled
end

local function noteFailure(state, why)
    state.failures = state.failures + 1
    state.logger.warn(why .. " (" .. state.failures .. " of " .. FAILURES_BEFORE_DISABLE .. ")")
    if state.failures >= FAILURES_BEFORE_DISABLE then
        Sync.disable(state, "three passes in a row could not finish")
    end
end

-- Every member the roster reported gets a baseline before anything else happens to him, which
-- is what keeps a newcomer's whole pre-guild history out of the pool. A member who left is
-- forgotten, and nothing of his is taken back.
function Sync.reconcile(state, members)
    local seen = {}
    local newcomers = 0
    for _, member in ipairs(members) do
        seen[member.uid] = true
        -- A member's starting point is taken only once his experience has really been read: one
        -- first seen offline reads as 0, and baselining that counted his whole existing total as
        -- newly earned and shared it on his first online pass (2026-11-19 co-op log).
        if member.online ~= false and not state.ledger:has(member.uid) then
            state.ledger:baseline(member.uid, member.exp)
            newcomers = newcomers + 1
        end
    end
    local leaving = {}
    for uid in pairs(state.ledger.rows) do
        if not seen[uid] then
            leaving[#leaving + 1] = uid
        end
    end
    for _, uid in ipairs(leaving) do
        state.ledger:forget(uid)
        -- Said out loud every time, because it is the one thing a host is most likely to expect
        -- and most likely to be wrong about: nothing comes back.
        state.logger.info(state.translate("outcome_left", { name = uid }))
    end
    return newcomers, #leaving
end

-- One pass. Returns a status word the suite asserts on:
--   disabled, no_roster, idle, invalid, dry_run, refused, applied
function Sync.pass(state)
    if state.disabled then
        return "disabled"
    end
    state.passes = state.passes + 1

    local rosters
    if state.engine.readRosters ~= nil then
        rosters = state.engine.readRosters()
    else
        local one = state.engine.readRoster()
        rosters = one ~= nil and { one } or nil
    end
    if rosters == nil then
        noteFailure(state, "the guild roster could not be read this pass")
        return "no_roster"
    end
    if #rosters == 0 then
        state.failures = 0
        return "idle"
    end
    -- Who joined and who left is settled across every guild at once, so a member of one guild is
    -- never taken for someone who left another.
    local everyone = {}
    for _, roster in ipairs(rosters) do
        for _, member in ipairs(roster.members or {}) do
            everyone[#everyone + 1] = member
        end
    end
    Sync.reconcile(state, everyone)
    -- Each guild is its own pass; the status said back is the last guild's.
    local status = "idle"
    for _, roster in ipairs(rosters) do
        status = Sync.passRoster(state, roster)
    end
    return status
end

function Sync.passRoster(state, roster)
    if roster == nil or roster.members == nil then
        noteFailure(state, "the guild roster could not be read this pass")
        return "no_roster"
    end
    state.failures = 0
    if #roster.members == 0 then
        -- Nobody is in a guild in this session yet, as on an empty server: wait, never a failure.
        return "idle"
    end


    local earned = {}
    for _, member in ipairs(roster.members) do
        if member.online ~= false then
            earned[member.uid] = state.ledger:peek(member.uid, member.exp) or 0
        end
    end

    local input = {
        settings = Sync.effectiveSettings(state),
        catalog = state.catalog,
        curve = state.curve,
        members = roster.members,
        earned = earned,
        guildName = roster.guildName,
        -- How the game answered the last grant, once one has been seen; until then the first
        -- catch-up grant is only a probe.
        landing = state.landing,
        probe = state.landing == nil,
    }
    local plan = Planner.plan(input)

    local ok, why = Planner.validate(plan, input)
    if not ok then
        -- The whole pass is discarded before the first write, and the ledger is left exactly
        -- where it was: nothing partial is ever applied.
        noteFailure(state, "this pass was refused before writing anything: " .. tostring(why))
        return "invalid"
    end

    for _, member in ipairs(roster.members) do
        if member.online ~= false then
            state.ledger:commit(member.uid, member.exp)
        end
    end

    -- The intent, in full, before anything is written. A host who sees nothing granted is the
    -- failure this mod is most likely to have, so when a pass grants nothing at all it also says
    -- what every member is waiting on, whatever the logging setting.
    local verbose = state.settings.logging == "verbose"
    -- When the technology axis grants nothing, the reason it granted nothing is the only useful
    -- thing the pass can say, so it is said at any logging level. A guild with nothing pending
    -- has nothing blocked either, so this stays silent once everyone has caught up.
    local nothingUnlocked = plan.totals.technology == 0
    if verbose or (nothingUnlocked and ((plan.unknownNames or 0) > 0
        or ((plan.unionSize or 0) == 0 and #(plan.online or {}) > 1))) then
        -- Addressed to whoever debugs the mod, so English.
        local emptyUnion = (plan.unionSize or 0) == 0 and #(plan.online or {}) > 1
        local log = (nothingUnlocked and ((plan.unknownNames or 0) > 0 or emptyUnion))
            and state.logger.warn
            or state.logger.verbose
        if log then log("technology union " .. tostring(plan.unionSize or 0)
            .. ", names not in the catalog " .. tostring(plan.unknownNames or 0)
            .. (plan.unknownSample and (" (first: " .. plan.unknownSample .. ")") or "")) end
        if log and emptyUnion then
            for _, member in ipairs(plan.online) do
                log("member " .. tostring(member.uid) .. " reads "
                    .. tostring(member.unlocked and #member.unlocked or "unreadable") .. " unlocked technologies")
            end
        end
    end
    for _, line in ipairs(Planner.describe(plan, state.translate,
        { blocked = verbose or nothingUnlocked, displayName = state.displayName })) do
        state.logger.info(line)
    end

    if plan.skipped ~= nil then
        return "dry_run"
    end
    if SettingsDef.isDryRun(state.settings) then
        return "dry_run"
    end

    local applied, reason, outcome = state.engine.applyPlanToGame(plan, roster)
    outcome = outcome or { members = {}, refused = {} }

    -- Credit is recorded for everything the write path says it granted, so this mod's own grant
    -- is never pooled and shared a second time. It is recorded even on a pass that stopped:
    -- what landed before the stop is on the receiver's save either way.
    for _, entry in ipairs(outcome.members or {}) do
        -- What landed is credited, never only what was asked: a game that lands more than a grant
        -- (an experience multiplier) would otherwise leave the excess to be read as earned and
        -- mirrored back and forth between members until both sat at the ceiling.
        -- Credit is the measured arrival when there is one: crediting the larger of the two left
        -- the part that never arrived outstanding, and his own earnings were then swallowed.
        state.ledger:credit(entry.uid, entry.observed ~= nil and entry.observed or (entry.experience or 0))
        local ratio = (entry.experience or 0) > 0 and (entry.observed or 0) > 0
            and entry.observed / entry.experience or nil
        if ratio ~= nil and ratio >= 0.25 and ratio <= 8 then
            -- A ratio outside this band is a clipped grant or an odd read, not how the game lands
            -- a grant, and one such read must not retune every later ask for the whole guild.
            -- Learned from the measured arrival, never assumed: 1 when the game lands what it is
            -- asked, above 1 under an experience multiplier. Kept in sane bounds so one odd read
            -- (a grant clipped at the level ceiling) cannot swing every later ask.
            state.landing = math.min(math.max(entry.observed / entry.experience, 0.05), 20)
        end
    end

    -- The outcome, measured rather than intended. Reading the two together is how a host sees
    -- that what he was told would happen is what happened.
    for _, line in ipairs(Sync.describeOutcome(state, outcome)) do
        state.logger.info(line)
    end

    if not applied then
        if outcome.disableAxis ~= nil then
            state.axisOff[outcome.disableAxis] = true
            state.logger.warn(state.translate(outcome.disableAxis == "technology"
                and "outcome_axis_off_technology" or "outcome_axis_off_experience"))
        end
        noteFailure(state, "this pass stopped partway: " .. tostring(reason))
        return "stopped"
    end
    state.failures = 0
    return "applied"
end

local REFUSAL_KEYS = {
    went_offline = "outcome_refused_offline",
    already_held = "outcome_refused_already_held",
    not_on_roster = "outcome_refused_left",
    no_technology_object = "outcome_refused_unreadable",
    no_experience_database = "outcome_refused_unreadable",
    no_experience_read = "outcome_refused_unreadable",
    no_character = "outcome_refused_unreadable",
}

-- What actually changed, in the game's own language, member by member.
function Sync.describeOutcome(state, outcome)
    local t = state.translate
    local lines = {}
    local granted = outcome.members or {}
    if #granted == 0 and #(outcome.refused or {}) == 0 then
        lines[#lines + 1] = t("outcome_none")
        return lines
    end
    lines[#lines + 1] = t("outcome_header")
    for _, entry in ipairs(granted) do
        local pieces = {}
        if entry.experience > 0 then
            pieces[#pieces + 1] = t("outcome_experience",
                { amount = Planner.number(entry.experience, t("number_group")),
                  level = entry.level or "?" })
        end
        if #entry.technology > 0 then
            local shown = {}
            for index = 1, math.min(#entry.technology, 6) do
                shown[index] = state.displayName and state.displayName(entry.technology[index])
                    or entry.technology[index]
            end
            local names = table.concat(shown, ", ")
            if #entry.technology > 6 then
                names = names .. " " .. t("plan_tech_more", { count = #entry.technology - 6 })
            end
            pieces[#pieces + 1] = t("outcome_technology",
                { count = #entry.technology, names = names })
        end
        lines[#lines + 1] = t("outcome_member",
            { name = entry.name or entry.uid, summary = table.concat(pieces, "; ") })
    end
    for _, refusal in ipairs(outcome.refused or {}) do
        lines[#lines + 1] = t(REFUSAL_KEYS[refusal.reason] or "outcome_refused_unreadable",
            { name = refusal.name or refusal.uid })
    end
    return lines
end

return Sync
