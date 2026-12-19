-- Per-member experience bookkeeping, and the whole answer to double-granting.
--
-- The mod cannot see experience being earned: a Lua hook on a native UFunction fires only for
-- script-VM calls, and the game grants experience natively. So a pass samples
-- each member's cumulative experience and works from what changed since the last pass. The
-- problem that creates is that the mod's own grants come back as a change too, and pooling
-- those would compound forever.
--
-- Two numbers per member solve it. `lastExp` is what the last pass saw. `creditOutstanding` is
-- what this mod has granted him and has not yet watched arrive. A rise is credited to our own
-- outstanding grant first, and only the remainder counts as earned:
--
--     delta      = exp - lastExp
--     attributed = min(delta, creditOutstanding)
--     earned     = delta - attributed
--
-- A grant that never lands leaves credit outstanding, which under-counts that member's later
-- earnings until it clears. Under-granting is the safe direction, and it self-corrects. There
-- is no safe direction for over-granting: nothing can subtract experience.
--
-- Nothing here touches a UObject or the file system, so it is a pure table and the suite can
-- drive years of passes through it in a millisecond.

local Ledger = {}

function Ledger.new()
    return setmetatable({ rows = {} }, { __index = Ledger })
end

function Ledger.rowFor(ledger, uid)
    if uid == nil then
        return nil
    end
    return ledger.rows[uid]
end

function Ledger.has(ledger, uid)
    return Ledger.rowFor(ledger, uid) ~= nil
end

-- Always the first thing done to a member, on join and on every rejoin. A member with no
-- baseline is never written to and never contributes earnings, which is what keeps a newcomer's
-- whole pre-guild history out of the pool.
function Ledger.baseline(ledger, uid, exp)
    if uid == nil then
        return nil
    end
    local row = { lastExp = math.floor(tonumber(exp) or 0), creditOutstanding = 0, passes = 0 }
    ledger.rows[uid] = row
    return row
end

-- Records what this mod granted, at the moment the write returned. Credit is never negative and
-- never reduced except by observing it arrive.
function Ledger.credit(ledger, uid, amount)
    local row = Ledger.rowFor(ledger, uid)
    amount = math.floor(tonumber(amount) or 0)
    if row == nil or amount <= 0 then
        return row
    end
    row.creditOutstanding = row.creditOutstanding + amount
    return row
end

-- What one sample WOULD report, without recording it. A pass plans from this and only commits
-- once the whole plan has validated, so a pass that refuses itself leaves the ledger exactly as
-- it found it.
--
-- A member with no baseline returns nil and a reason: he is not written to and not counted this
-- pass. A member whose experience went DOWN (a character the save restored, a seat that changed
-- under the same UId) reports nothing earned.
function Ledger.peek(ledger, uid, exp)
    local row = Ledger.rowFor(ledger, uid)
    if row == nil then
        return nil, "no baseline"
    end
    local delta = math.floor(tonumber(exp) or 0) - row.lastExp
    if delta <= 0 then
        return 0, 0
    end
    local attributed = math.min(delta, row.creditOutstanding)
    return delta - attributed, attributed
end

-- Records the sample peek reported: the mark moves forward and this mod's own grant is cleared
-- by as much of it as has now arrived. The mark never moves down: experience never falls in the
-- game, so a lower reading is a wrong read (a player riding a pal read the mount's experience,
-- Nexus report 6dfd37b9, 2026-12-13), and lowering the mark to it made the climb back to the true
-- value count as millions earned and shared on every mount and dismount. A real fall (a restored
-- save) only means nothing is counted until he passes his old mark, the safe direction.
function Ledger.commit(ledger, uid, exp)
    local row = Ledger.rowFor(ledger, uid)
    if row == nil then
        return nil, "no baseline"
    end
    local earned, attributed = Ledger.peek(ledger, uid, exp)
    row.passes = row.passes + 1
    row.lastExp = math.max(row.lastExp, math.floor(tonumber(exp) or 0))
    row.creditOutstanding = row.creditOutstanding - attributed
    return earned, attributed
end

-- One sample, peeked and committed in one step.
function Ledger.observe(ledger, uid, exp)
    return Ledger.commit(ledger, uid, exp)
end

-- Leaving a guild drops the row and removes nothing from the player: no reflected function can
-- take back an unlock or subtract experience, and stripping a player because he left is exactly
-- the outcome this mod is built to avoid.
function Ledger.forget(ledger, uid)
    if uid == nil then
        return false
    end
    local had = ledger.rows[uid] ~= nil
    ledger.rows[uid] = nil
    return had
end

function Ledger.count(ledger)
    local count = 0
    for _ in pairs(ledger.rows) do
        count = count + 1
    end
    return count
end

-- Everything this mod has granted and not yet watched arrive, across the guild. A number that
-- climbs and never falls is the sign that grants are not landing.
function Ledger.outstanding(ledger)
    local total = 0
    for _, row in pairs(ledger.rows) do
        total = total + row.creditOutstanding
    end
    return total
end

return Ledger
