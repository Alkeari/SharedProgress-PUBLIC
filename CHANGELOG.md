# Changelog

## v1.1.0 - 2026-12-19

Fixed: mounting and dismounting a pal could give you and your guild millions of experience. In some worlds a host's pals carry the host's own player id, so a ridden pal was taken for the host. The mod now reads and changes only real player characters, and a reading that drops and comes back no longer counts as earned.
Fixed: technology sharing could crash a dedicated server or a co-op host as soon as a member had something to unlock, for example when a friend joined. Each unlock now goes through that member's own connection, and the technology name is sent in the form the game reads.
Fixed: on a co-op host, a technology meant for a guest was asked for as the host, so guests never received it.
Fixed: a technology a member cannot pay for with their technology points no longer switches technology sharing off for the session. The mod now unlocks only what their points cover, and the rest as they earn more.
Fixed: the notice that a newer version is out now waits until your character has been in the world for a minute, so it no longer shows during character creation.
Added: technologies new in Palworld v1.1 are now shared. Two of the 15, the Panthalus and Astralym statues, need a boss each member must beat first, so the mod names them and leaves them to the player.
Added: settings.lua now comes in your game's language. The first time the mod loads a world, it swaps the file for the translated copy, but only if you have not edited it yet.

## v1.0.6 - 2026-11-22

Fixed: one technology that the game refused to unlock (for example AutoMealPouch_Tier1) switched technology sharing off for the whole session and wrote nothing from that pass. That technology is now skipped and logged with the game's error, and every other technology in the pass is still unlocked.

## v1.0.5 - 2026-11-22

Fixed: technology was not shared between guild members; every pass said there was nothing to grant even when one member had technologies the other lacked.
Changed: if a member's unlocked technology cannot be read, the log now says so instead of treating them as having none.

## v1.0.4 - 2026-11-20

Fixed: when the game gave a member experience other than the amount the mod asked for, the part that never arrived was left counted against that member, so his own later experience was not shared with the guild.
Fixed: one clipped or unusual experience grant could change how much the mod asked for from every member afterward; only readings that look like a real game multiplier are now learned from.

## v1.0.3 - 2026-11-20

Fixed: members could still be carried past the guild's highest level when the game gave more or less experience than the mod asked for; the mod now learns how the game lands a grant, starts with a small first grant, and asks for the amount that lands correctly.
Fixed: with experience sharing and level catch-up both on, the same experience was counted twice, so a member could end up above the member they were catching up to.

## v1.0.2 - 2026-11-20

Fixed: when the game gave a member more experience than the mod asked for, the extra was counted as newly earned and shared back and forth between members, so levels could climb far past the guild's highest; the experience that actually arrived is now counted.

## v1.0.1 - 2026-11-19

Fixed: players in the world were reported as offline ("0 of 2 member(s) online"), so nothing was ever shared; every guild member who is in the world is now seen as online, in singleplayer, co-op and on dedicated servers.
Fixed: the mod could switch itself off at startup for the whole session ("was not found on this game build"); it now checks once the world has loaded.
Fixed: a co-op host could crash when another player joined; a joining player is left alone until they control their character, and the game call behind the crash is no longer made.
Fixed: a player's existing experience could be counted as newly earned the first time they were seen online, and shared out to the guild.
Fixed: members of different guilds on one world were treated as one guild; each guild now shares only within itself.
Added: if the mod ever ends a game session, the next start names the cause in UE4SS.log and switches that step off for good.

## v1.0.0 - 2026-11-15

Added: once per game start the mod looks up its newest published version and tells you in the game's on-screen log, in your game's language, only when a newer one exists; checkForUpdates in settings.lua turns this off.
