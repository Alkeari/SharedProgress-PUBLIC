-- ============================================================================
-- {title}
-- {header_edit}
--
-- {header_ucm}
--
-- ---------------------------------------------------------------------------
-- {where_heading}
-- ---------------------------------------------------------------------------
-- {where_authority}
--
-- {where_oneway}
-- ---------------------------------------------------------------------------

return {

    -- ------------------------------------------------------------------------
    -- {section_shared}
    -- ------------------------------------------------------------------------

    -- {about_shareTechnology}
    -- {options}: on, off
    shareTechnology = "on",  -- {desc_shareTechnology}

    -- {about_shareLevel}
    -- {options}: catch_up, off
    shareLevel = "catch_up",  -- {desc_shareLevel}

    -- {about_shareExperience_mirror|hang}
    -- {about_shareExperience_split|hang}
    -- {about_shareExperience_own}
    -- {options}: mirror, split, off
    shareExperience = "mirror",  -- {desc_shareExperience}

    -- ------------------------------------------------------------------------
    -- {section_amount}
    -- ------------------------------------------------------------------------

    experienceShareRate = 100,  -- {desc_experienceShareRate}

    levelCatchUpCeiling = 0,  -- {desc_levelCatchUpCeiling}

    maxExpPerPass = 0,  -- {desc_maxExpPerPass}

    syncIntervalSeconds = 5,  -- {desc_syncIntervalSeconds}

    minimumGuildSize = 2,  -- {desc_minimumGuildSize}

    -- ------------------------------------------------------------------------
    -- {section_safety}
    -- ------------------------------------------------------------------------

    -- {about_dryRun}
    -- {options}: on, off
    dryRun = "on",  -- {desc_dryRun}

    -- {about_checkForUpdates}
    checkForUpdates = true,  -- {desc_checkForUpdates}

    -- {options}: quiet, normal, verbose
    logging = "normal",  -- {desc_logging}
}
