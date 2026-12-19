-- ============================================================================
-- Shared Progress settings
-- Edit values and save. The mod re-reads this file while the game runs and
-- applies the change on the next pass; no restart, and it makes no difference
-- whether you edit the file in a text editor or from an in-game settings
-- screen. A bad value never breaks the mod: it logs one line naming the mistake
-- and keeps the default for that entry, and a file that will not parse (a
-- half-saved file, a missing comma) leaves the settings already in force
-- exactly as they were. A mod update reinstalls this file with defaults;
-- re-apply your edits after. While this file is still exactly as it shipped,
-- the mod swaps it for the copy in your game's language once, the first time it
-- loads a world; after you edit it, it is never touched.
--
-- If you also run the Universal Config Manager mod, every setting in this file
-- can be changed from inside the game, under Options, Mod Configs. Shared
-- Progress does not need it and never will: this file is the source of truth.
--
-- ---------------------------------------------------------------------------
-- WHERE THIS RUNS, AND WHAT IT CAN AND CANNOT UNDO
-- ---------------------------------------------------------------------------
-- Shared Progress runs only where the world's authority lives: your own game in
-- singleplayer, the host's game in co-op, or the dedicated server. On a client
-- it does nothing at all and this file is not read, so the host's or server's
-- copy of this file is the one that decides for everyone.
--
-- Everything this mod can do is one way. Palworld gives a mod no way to remove
-- a technology unlock or to subtract experience, so a member who receives
-- either keeps it: leaving the guild takes nothing back, and neither does
-- turning a setting off. That is why dryRun starts on. Leave it on for a
-- session, read the [SharedProgress] lines in UE4SS.log, and only then decide.
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- What is shared
    -- ------------------------------------------------------------------------

    -- The guild's unlocked technologies are pooled and offered to every member.
    -- The game itself decides whether a member may have each one, exactly as it
    -- does on the technology screen: level, prerequisite technology, tower boss
    -- and guild lab research all still apply, and so does the point cost. A
    -- member who is not there yet keeps the technology pending for a later
    -- pass.
    -- Options: on, off
    shareTechnology = "on",  -- Share unlocked technologies across the guild, as a union; nobody ever loses one.

    -- Level is not stored in Palworld: it is worked out from experience. So
    -- "share level" can only mean granting a member the experience he is short
    -- of the guild's highest level, once, and it can never lower anybody.
    -- Options: catch_up, off
    shareLevel = "catch_up",  -- Bring members below the guild's highest level up to it; off leaves each member's level alone.

    -- mirror: what any member earns, every other member also receives, so the
    --   guild's total experience multiplies by the number of members.
    -- split: everything earned in the interval is pooled and divided equally,
    --   so the guild's total is unchanged and the fast player carries the slow.
    -- Nobody ever receives his own earnings back in either mode.
    -- Options: mirror, split, off
    shareExperience = "mirror",  -- How earned experience reaches other members: mirror gives everyone what any member earned, split pools it and divides it equally, off shares none.

    -- ------------------------------------------------------------------------
    -- How much, and how fast
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- Percent of the shared experience actually granted; 50 halves it, 0 is the same as off.

    levelCatchUpCeiling = 0,  -- Highest level catch-up may raise anyone to; 0 follows the guild's highest level, and 100 is the game maximum either way.

    maxExpPerPass = 0,  -- Largest experience grant a single member may receive in one pass; 0 removes the limit and lets catch-up land at once.

    syncIntervalSeconds = 5,  -- Seconds between passes; a longer interval is gentler on a busy server and slower to catch a newcomer up.

    minimumGuildSize = 2,  -- Members a guild needs before anything is shared; 2 keeps a solo player untouched.

    -- ------------------------------------------------------------------------
    -- Safety and diagnostics
    -- ------------------------------------------------------------------------

    -- On, the mod does everything except write: it reads the guild, works out
    -- exactly what it would grant each member, and prints that plan to
    -- UE4SS.log. Nothing reaches anyone's save. Read a few passes before you
    -- turn it off, because nothing this mod writes can be taken back.
    -- Options: on, off
    dryRun = "on",  -- Log every change the mod would make without making any of it; on is the safe way to see what the mod would do to your save.

    -- Once per game start the mod asks alkeari.com for its newest published
    -- version and, only when a newer one exists, says so in the game's
    -- on-screen log. Nothing is sent but the request itself. Turning it off
    -- mid-session silences a notice still pending; turning it on takes effect
    -- the next time the game starts.
    checkForUpdates = true,  -- Whether the mod tells you when a newer version of it is published.

    -- Options: quiet, normal, verbose
    logging = "normal",  -- How much this mod writes to the UE4SS log; quiet keeps the load line, warnings and problems.
}
