# Shared Progress

Shared Progress shares technology, experience and level across everyone in a Palworld guild so nobody falls behind. It starts in dry-run mode, which only logs what it would give.

## Availability

- [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3840336973)
- [Nexus Mods](https://www.nexusmods.com/palworld/mods/6096)
- [CurseForge](https://www.curseforge.com/palworld/lua-code-mods/shared-progress)
- [Thunderstore](https://thunderstore.io/c/palworld/p/Alkeari/SharedProgress/)

## AI Disclosure

Shared Progress is made by Alkeari.

AI is solely used for the following items:

- Minimal assistance with code: bug fixes and updates
- Restructuring code for organization and clarity
- README
- Changelog
- Translations

## What It Does

- On the host, it reads the guild roster, each member's unlocked technologies and each member's level and experience.
- It works out what would bring the guild level: technologies shared as a union, members below the guild's highest level caught up, and earned experience mirrored or split.
- A shared technology still costs the member its technology points, and waits until they can pay.
- With `dryRun` on, as it ships, it only writes that plan to the UE4SS log. Turn `dryRun` off and it grants it through the game's own functions, then logs what actually changed.
- Every grant is checked as it lands; one it cannot confirm stops the pass and turns that kind of sharing off for the session. A technology the game refuses to unlock is skipped and logged, and the rest are still shared.
- If it ever ends a game session, the next start names the cause in the UE4SS log and switches that step off for good.

## Requirements

- Palworld on Steam. The Microsoft Store and Game Pass builds are not supported.

## Installation

On a dedicated server, install the same files on the server as well: the part that changes the shared world runs where the world's authority lives.

## Configuration

Every setting is in `Scripts\settings.lua` inside the mod folder. Each setting sits under a plain sentence saying what it does, in your game's language once the mod has loaded a world.

Save the file and the change applies on the next pass while the game runs, wherever the setting allows it; a value the mod cannot use is named in the log and that setting keeps its default. An update reinstalls the file with defaults, so keep a copy of your edits.

- `shareTechnology`, `shareLevel`, `shareExperience`: what is shared, each with its own off value.
- `experienceShareRate`, `levelCatchUpCeiling`, `maxExpPerPass`: how much experience and level a grant may carry.
- `syncIntervalSeconds`, `minimumGuildSize`: how often a pass runs and how big a guild must be.
- `dryRun`: on by default; the mod only logs what it would grant.
- `logging`: how much the mod writes to the UE4SS log.
- `checkForUpdates`: once per game start, the mod reads its newest published version from `alkeari.com/updates/shared-progress.json` and tells you in the on-screen log only when a newer one exists.
- Nothing is sent but that one request. It is on by default; set `checkForUpdates` to `false` to turn it off.

Every setting is also on the Mod Configs tab of [Universal Config Manager](https://www.nexusmods.com/palworld/mods/5545) if you run it, so you can change them without leaving the game. It is entirely optional and this mod never requires it.

## Compatibility

- **Host side.** The sync runs where the world's authority is: your own game in singleplayer, the co-op host's game, or the dedicated server.
- **Client side: none.** A joining player never runs the sync at all, so a copy of the settings on a joining player's machine is ignored and the host's values are the ones that apply.
- Install the same files on a dedicated server; that is where the sync runs, and it is the same package rather than a server build.
- Singleplayer is a guild of one, so there is nothing to share and the sync does nothing there.
- It never removes or lowers anything, and leaving a guild takes nothing back.
- By default the mod only plans: `dryRun` is on, so it works out exactly what it would grant and writes that to the log instead of granting it. Set `dryRun` to off to let it grant.
- If a Palworld update renames something it depends on, it logs one line and stands down rather than writing anything.

## License

License terms are in the [Alkeari License Agreement](https://alkeari.com/license/).
