-- The plan: what a pass WOULD do, as a plain table with no engine in it.
--
-- Every write this mod can make is one-way. The game exposes no function that removes a
-- technology unlock or subtracts experience, so a wrong write is permanent on someone else's
-- save. That is why the decision and the write are separated here: this module decides, it
-- touches nothing, and it is the only thing the offline suite can prove.
--
-- The axes, and why they are not symmetrical:
--   technology  grantable and idempotent. The union of what the guild has unlocked is offered to
--               each member, and the GAME decides whether he may have it: this module never
--               reimplements the eligibility rules, it asks. A refusal is not a failure, it is a
--               member who is not there yet, and the name stays pending for a later pass.
--   level       not an axis of its own. Level is a lookup of cumulative experience against the
--               game's own curve, so "share level" can only be a bounded catch-up grant of the
--               difference, and it can never lower anyone.
--   experience  the only unbounded, continuous write, so it carries every guard: a per-member
--               ledger that keeps this mod's own grants out of the pool, a share rate, a
--               per-pass cap, and the hard level-100 ceiling.
--   points      never an axis. technologyPointPerLevel is 6, so sharing experience already
--               shares technology points; granting both would double-grant by construction.
--
-- Nothing here removes anything, because nothing can be removed.

local Technology = require("technology")
local SettingsDef = require("settingsdef")

local Planner = {}

local function toSet(value)
    local set = {}
    if type(value) ~= "table" then
        return set
    end
    if #value > 0 then
        for _, name in ipairs(value) do
            set[name] = true
        end
        return set
    end
    for name, held in pairs(value) do
        if held then
            set[name] = true
        end
    end
    return set
end

-- A member's unlocked names in the catalog's spelling, whatever case the game read them in.
local function unlockedSet(catalog, value)
    local set = {}
    for name in pairs(toSet(value)) do
        set[catalog ~= nil and Technology.canonical(catalog, name) or name] = true
    end
    return set
end

Planner.toSet = toSet

local function isOnline(member)
    return member.online ~= false
end

local function integer(value)
    return math.floor(tonumber(value) or 0)
end

-- Why the game is likely refusing a technology, in the order that puts the checks this module
-- can verify itself before the one it can only infer. The engine hands back a single boolean, so
-- the last reason is explicitly a guess and is worded as one wherever it is shown.
function Planner.blockedReason(catalog, member, name, unlocked)
    local row = Technology.get(catalog, name)
    if row == nil then
        return "unknown", nil
    end
    if integer(member.level) < row.levelCap then
        return "level", row.levelCap
    end
    if row.requireTechnology ~= nil and not unlocked[row.requireTechnology] then
        return "prerequisite", row.requireTechnology
    end
    if row.requireTowerBoss ~= nil then
        return "tower_boss", row.requireTowerBoss
    end
    if row.requireResearchId ~= nil then
        return "research", row.requireResearchId
    end
    return "refused", nil
end

local function planTechnology(context, member, union, unlocked, denied)
    local catalog = context.catalog
    local grant = {}
    local blocked = {}
    if not SettingsDef.sharesTechnology(context.settings) then
        return { grant = grant, blocked = blocked, offered = 0 }
    end
    local offered = 0
    local pending = {}
    for name in pairs(union) do
        if not unlocked[name] and not denied[name] then
            pending[#pending + 1] = name
        end
    end
    pending = Technology.inOrder(catalog, pending)
    -- The game charges each unlock to the member and refuses it when he is short. An unread
    -- balance is nil and limits nothing: the write reads every unlock back either way.
    local left = { [false] = member.points, [true] = member.bossPoints }
    for _, name in ipairs(pending) do
        offered = offered + 1
        local verdict = false
        if type(member.eligible) == "function" then
            local ok, result = pcall(member.eligible, name)
            verdict = ok and result == true
        else
            -- Decided from the shipped game data alone. The game's own eligibility functions
            -- crashed a co-op host on 2026-11-19 (the crash guard named them), so none is called.
            -- A tower boss requirement is the player's own and cannot be read safely, so it blocks;
            -- guild lab research is shared by the guild, and a member already holding the name
            -- proves it done. The write path still reads back every unlock and stops if one
            -- does not arrive.
            local reason = Planner.blockedReason(catalog, member, name, unlocked)
            verdict = reason == "research" or reason == "refused"
        end
        local row = Technology.get(catalog, name)
        local boss = row ~= nil and row.isBossTechnology
        local cost = row ~= nil and row.cost or 0
        local short = verdict and left[boss] ~= nil and cost > left[boss]
        if short then
            blocked[#blocked + 1] = { name = name, reason = "refused" }
        elseif verdict then
            left[boss] = left[boss] ~= nil and left[boss] - cost or nil
            grant[#grant + 1] = name
        else
            local reason, detail = Planner.blockedReason(catalog, member, name, unlocked)
            blocked[#blocked + 1] = { name = name, reason = reason, detail = detail }
        end
    end
    return { grant = grant, blocked = blocked, offered = offered }
end

local function planExperience(context, member, earnedByUid, totalEarned, onlineCount)
    local settings = context.settings
    local curve = context.curve
    local parts = {}
    local clamps = {}
    local requested = 0

    -- What the member receives from the others' earnings comes first: catch-up is then worked
    -- out from where that leaves him. Worked out apart, the same experience was counted twice,
    -- once in the gap to the leader and once as a share, and the member landed above the leader
    -- by what the leader had just earned, who was then himself behind.
    local share = 0
    if SettingsDef.sharesExperience(settings) and onlineCount > 1 then
        local own = integer(earnedByUid[member.uid])
        if settings.shareExperience == "mirror" then
            share = totalEarned - own
        else
            share = math.floor(totalEarned / onlineCount) - own
        end
        if share > 0 then
            share = math.floor(share * settings.experienceShareRate / 100)
        end
        if share < 0 then
            share = 0
        end
    end

    if SettingsDef.sharesLevel(context.settings) and context.targetLevel ~= nil then
        if integer(member.level) < context.targetLevel then
            local owed = curve:expToReach(context.targetLevel, integer(member.exp) + share) or 0
            if owed > 0 and context.probe then
                -- Nothing has been granted yet this session, so what the game does with a grant
                -- is unknown: a game that lands more than asked would carry this member past
                -- the target, and the next pass would then pull everyone up to HIM, round after
                -- round. Asking a tenth first shows how a grant lands before the rest is asked.
                owed = math.max(1, math.ceil(owed / 10))
            end
            if owed > 0 then
                parts[#parts + 1] = { kind = "catch_up", amount = owed,
                    targetLevel = context.targetLevel }
                requested = requested + owed
            end
        end
    end

    if share > 0 then
        parts[#parts + 1] = { kind = "share", amount = share, mode = settings.shareExperience }
        requested = requested + share
    end

    local total = requested
    local headroom = curve:headroom(integer(member.exp))
    if total > headroom then
        clamps[#clamps + 1] = { by = "levelCeiling", from = total, to = headroom }
        total = headroom
    end
    local cap = integer(settings.maxExpPerPass)
    if cap > 0 and total > cap then
        clamps[#clamps + 1] = { by = "maxExpPerPass", from = total, to = cap }
        total = cap
    end
    -- Everything above is in experience that should ARRIVE. A game that lands more or less than
    -- it is asked (an experience multiplier) is answered by asking for the amount that lands as
    -- wanted; `expected` keeps the arriving figure, which is what the cap and ceiling bound.
    local expected = total
    local landing = tonumber(context.landing)
    if landing ~= nil and landing > 0 and total > 0 then
        -- Rounded up, so a member always reaches the level he is owed: rounded down he stops
        -- short of a level boundary by under one grant's worth and never arrives. The arriving
        -- amount can then exceed `expected` by less than `landing` experience, which the game's
        -- own ceiling clamps and which is far below a level.
        total = math.max(1, math.ceil(total / landing))
    end
    return { total = total, expected = expected, requested = requested, parts = parts,
        clamps = clamps }
end

-- Builds the plan. `input` is:
--   settings   a resolved table from settingsdef.normalize
--   catalog    the technology vocabulary
--   curve      the level curve
--   guildName  what the guild calls itself, or nil
--   members    { uid, name, level, exp, online, unlocked, denied, eligible(name) }
--   earned     { [uid] = experience that member earned himself since the last pass }
--
-- Members are the roster the authority could resolve. A member marked offline is counted and
-- named and never planned for: he has no live handle, and whether writing to an offline member
-- is even safe is an open question this mod declines to try.
function Planner.plan(input)
    local settings = input.settings or SettingsDef.defaults()
    local members = input.members or {}
    local earned = input.earned or {}

    local plan = {
        guildName = input.guildName,
        dryRun = SettingsDef.isDryRun(settings),
        memberCount = #members,
        online = {},
        offline = {},
        members = {},
        unionSize = 0,
        unknownNames = 0,
        targetLevel = nil,
        totals = { experience = 0, technology = 0 },
        skipped = nil,
    }

    for _, member in ipairs(members) do
        if isOnline(member) then
            plan.online[#plan.online + 1] = member
        else
            plan.offline[#plan.offline + 1] = member.name or tostring(member.uid)
        end
    end
    local onlineCount = #plan.online

    if onlineCount < integer(settings.minimumGuildSize) then
        plan.skipped = "guild_too_small"
        return plan
    end
    if not SettingsDef.sharesTechnology(settings) and not SettingsDef.sharesLevel(settings)
        and not SettingsDef.sharesExperience(settings) then
        plan.skipped = "nothing_shared"
        return plan
    end

    local context = {
        settings = settings,
        catalog = input.catalog,
        curve = input.curve,
        landing = input.landing,
        probe = input.probe,
    }

    local union = {}
    local unlockedByUid = {}
    local highestLevel = 0
    local totalEarned = 0
    for _, member in ipairs(plan.online) do
        local unlocked = unlockedSet(context.catalog, member.unlocked)
        unlockedByUid[member.uid] = unlocked
        for name in pairs(unlocked) do
            if Technology.has(context.catalog, name) then
                if not union[name] then
                    union[name] = true
                    plan.unionSize = plan.unionSize + 1
                end
            else
                plan.unknownNames = plan.unknownNames + 1
                plan.unknownSample = plan.unknownSample or tostring(name)
            end
        end
        if integer(member.level) > highestLevel then
            highestLevel = integer(member.level)
        end
        totalEarned = totalEarned + integer(earned[member.uid])
    end

    if SettingsDef.sharesLevel(settings) then
        local target = highestLevel
        local ceiling = integer(settings.levelCatchUpCeiling)
        if ceiling > 0 and ceiling < target then
            target = ceiling
        end
        if target > context.curve.maxLevel then
            target = context.curve.maxLevel
        end
        if target > 0 then
            context.targetLevel = target
            plan.targetLevel = target
        end
    end

    for _, member in ipairs(plan.online) do
        local unlocked = unlockedByUid[member.uid]
        local denied = toSet(member.denied)
        -- A member whose unlocked set could not be read is offered nothing: read as empty, he
        -- would be offered the whole union, all of which he may already hold.
        local technology = member.unlocked == nil and { grant = {}, blocked = {}, offered = 0 }
            or planTechnology(context, member, union, unlocked, denied)
        local experience = planExperience(context, member, earned, totalEarned, onlineCount)
        plan.members[#plan.members + 1] = {
            uid = member.uid,
            name = member.name,
            level = integer(member.level),
            exp = integer(member.exp),
            earned = integer(earned[member.uid]),
            technology = technology,
            experience = experience,
        }
        plan.totals.experience = plan.totals.experience + experience.total
        plan.totals.technology = plan.totals.technology + #technology.grant
    end

    return plan
end

-- The gate between planning and writing: a plan that does not validate is discarded whole, and
-- the pass writes nothing at all. Half a plan is never applied.
--
-- `roster` is the same member list the plan was built from, so validation reads the live values
-- again rather than trusting what the plan copied out of them.
function Planner.validate(plan, input)
    if type(plan) ~= "table" then
        return false, "there is no plan"
    end
    if plan.skipped ~= nil then
        return true
    end
    local settings = input.settings or SettingsDef.defaults()
    local catalog = input.catalog
    local curve = input.curve
    local earned = input.earned or {}
    local byUid = {}
    -- The union is recomputed here from the live roster rather than read out of the plan: a
    -- grant is only ever legitimate because some other member in this guild already holds it.
    local union = {}
    local totalEarned = 0
    for _, member in ipairs(input.members or {}) do
        byUid[member.uid] = member
        if member.online ~= false then
            for name in pairs(unlockedSet(catalog, member.unlocked)) do
                union[name] = true
            end
            totalEarned = totalEarned + integer(earned[member.uid])
        end
    end
    local cap = integer(settings.maxExpPerPass)
    local ceiling = curve:totalForLevel(curve.maxLevel)

    for _, entry in ipairs(plan.members) do
        local who = tostring(entry.name or entry.uid)
        local member = byUid[entry.uid]
        if member == nil then
            return false, who .. " is not on the roster this plan was built from"
        end
        if member.online == false then
            return false, who .. " is offline and is never written to"
        end
        local asked = entry.experience.total
        if math.type(asked) ~= "integer" or asked < 0 then
            return false, who .. " has an experience grant that is not a whole positive number"
        end
        -- The cap and the ceiling bound what ARRIVES, which is the asked amount only while the
        -- game lands what it is asked.
        local total = (input.landing ~= nil and entry.experience.expected) or asked
        if cap > 0 and total > cap then
            return false, who .. " would receive more experience in one pass than maxExpPerPass allows"
        end
        if integer(member.exp) + total > ceiling then
            return false, who .. " would be taken past the level " .. curve.maxLevel .. " ceiling"
        end
        -- Every unit of experience has to name where it came from. An amount with no reason
        -- behind it is exactly the shape of a bug that cannot be undone.
        if total > 0 and #entry.experience.parts == 0 then
            return false, who .. " would receive experience for no stated reason"
        end
        for _, part in ipairs(entry.experience.parts) do
            if part.kind == "share" and totalEarned <= 0 then
                return false, who .. " would receive a share of experience nobody earned"
            end
            if part.kind == "catch_up" then
                if plan.targetLevel == nil then
                    return false, who .. " would be caught up to no level in particular"
                end
                if integer(member.level) >= plan.targetLevel then
                    return false, who .. " would be caught up to a level he is already at"
                end
            end
        end
        local unlocked = unlockedSet(catalog, member.unlocked)
        local seen = {}
        for _, name in ipairs(entry.technology.grant) do
            if not Technology.has(catalog, name) then
                return false, who .. " would be granted " .. tostring(name)
                    .. ", which is not a technology this game has"
            end
            if unlocked[name] then
                return false, who .. " would be granted " .. tostring(name)
                    .. ", which he already has"
            end
            if not union[name] then
                return false, who .. " would be granted " .. tostring(name)
                    .. ", which nobody in this guild has unlocked"
            end
            if seen[name] then
                return false, who .. " would be granted " .. tostring(name) .. " twice"
            end
            seen[name] = true
        end
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Reading a plan
-- ---------------------------------------------------------------------------

-- 4281905 as 4,281,905, with the group separator the language file chooses.
function Planner.number(value, separator)
    local digits = tostring(math.floor(tonumber(value) or 0))
    local sign = ""
    if digits:sub(1, 1) == "-" then
        sign = "-"
        digits = digits:sub(2)
    end
    if separator == nil or separator == "" or #digits <= 3 then
        return sign .. digits
    end
    local out = ""
    local count = 0
    for index = #digits, 1, -1 do
        out = digits:sub(index, index) .. out
        count = count + 1
        if count % 3 == 0 and index > 1 then
            out = separator .. out
        end
    end
    return sign .. out
end

local DEFAULT_NAMES = 6

-- The dry run a host reads before he lets anything write: one header, one line per member, the
-- totals, and a closing line that says nothing was written. `t` is a translator taking
-- (key, vars); i18n's is the one the mod uses.
function Planner.describe(plan, t, opts)
    opts = opts or {}
    local maxNames = opts.maxNames or DEFAULT_NAMES
    local separator = t("number_group")
    if separator == "number_group" then
        separator = ","
    end
    local function n(value)
        return Planner.number(value, separator)
    end

    local lines = {}
    local function add(key, vars)
        lines[#lines + 1] = t(key, vars)
    end

    add(plan.dryRun and "plan_dry_run" or "plan_live")
    if plan.guildName ~= nil and plan.guildName ~= "" then
        add("plan_header", { guild = plan.guildName, online = #plan.online,
            members = plan.memberCount })
    else
        add("plan_header_unnamed", { online = #plan.online, members = plan.memberCount })
    end
    if #plan.offline > 0 then
        add("plan_offline", { count = #plan.offline,
            names = table.concat(plan.offline, ", ") })
    end

    if plan.skipped == "guild_too_small" then
        add("plan_skipped_small", { online = #plan.online })
        return lines
    end
    if plan.skipped == "nothing_shared" then
        add("plan_skipped_nothing")
        return lines
    end

    for _, entry in ipairs(plan.members) do
        local pieces = {}
        for _, part in ipairs(entry.experience.parts) do
            if part.kind == "catch_up" then
                pieces[#pieces + 1] = t("plan_exp_catch_up",
                    { amount = n(part.amount), level = part.targetLevel })
            elseif part.mode == "split" then
                pieces[#pieces + 1] = t("plan_exp_share_split", { amount = n(part.amount) })
            else
                pieces[#pieces + 1] = t("plan_exp_share_mirror", { amount = n(part.amount) })
            end
        end
        for _, clamp in ipairs(entry.experience.clamps) do
            if clamp.by == "maxExpPerPass" then
                pieces[#pieces + 1] = t("plan_exp_capped_pass", { amount = n(clamp.to) })
            else
                pieces[#pieces + 1] = t("plan_exp_capped_ceiling", { amount = n(clamp.to) })
            end
        end
        local granted = entry.technology.grant
        if #granted > 0 then
            local shown = {}
            for index = 1, math.min(#granted, maxNames) do
                shown[index] = opts.displayName and opts.displayName(granted[index])
                    or granted[index]
            end
            local names = table.concat(shown, ", ")
            if #granted > maxNames then
                names = names .. " " .. t("plan_tech_more", { count = #granted - maxNames })
            end
            pieces[#pieces + 1] = t("plan_tech", { count = #granted, names = names })
        end
        if #pieces == 0 then
            pieces[1] = t("plan_member_nothing")
        end
        add("plan_member", { name = entry.name or entry.uid, level = entry.level,
            summary = table.concat(pieces, "; ") })

        if opts.blocked and #entry.technology.blocked > 0 then
            local reasons = {}
            for index = 1, math.min(#entry.technology.blocked, maxNames) do
                local blocked = entry.technology.blocked[index]
                local shownName = opts.displayName and opts.displayName(blocked.name)
                    or blocked.name
                if blocked.reason == "level" then
                    reasons[#reasons + 1] = t("blocked_level",
                        { technology = shownName, level = blocked.detail })
                elseif blocked.reason == "prerequisite" then
                    reasons[#reasons + 1] = t("blocked_prerequisite",
                        { technology = shownName, other = opts.displayName
                            and opts.displayName(blocked.detail) or blocked.detail })
                elseif blocked.reason == "tower_boss" then
                    reasons[#reasons + 1] = t("blocked_tower_boss",
                        { technology = shownName, boss = blocked.detail })
                elseif blocked.reason == "research" then
                    reasons[#reasons + 1] = t("blocked_research",
                        { technology = shownName, research = blocked.detail })
                else
                    reasons[#reasons + 1] = t("blocked_refused", { technology = shownName })
                end
            end
            if #entry.technology.blocked > maxNames then
                reasons[#reasons + 1] = t("plan_tech_more",
                    { count = #entry.technology.blocked - maxNames })
            end
            add("plan_blocked", { name = entry.name or entry.uid,
                summary = table.concat(reasons, "; ") })
        end
    end

    add("plan_totals", { experience = n(plan.totals.experience),
        technology = plan.totals.technology, members = #plan.members })
    if plan.dryRun then
        add("plan_dry_run_footer")
    end
    return lines
end

return Planner
