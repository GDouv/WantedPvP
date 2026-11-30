# Grudgekeeper Public

**Grudgekeeper for everyone, not only your guild.** Who you killed, who killed you and how often, a public leaderboard, and kill orders with bounties, shared with every player on your side who runs the addon.

> **Unofficial fork of [Grudgekeeper](https://www.curseforge.com/wow/addons/grudgekeeper) by vebjorn (Ryggsekken)**, used under its MIT license. All the credit for the addon itself (the ledger, letters, kill orders, sprees, titles, notes, art and sounds) goes to the original author. This fork only changes how it is shared. For guild use, please use the original.

## What is different from Grudgekeeper

- **Shared on a hidden public channel instead of the guild channel.** The addon joins it by itself a few seconds after login, and it never shows in your chat windows. The leaderboard, kill orders, bounties, Shame/Kudos notes and "Killed us" are the community's: every player on your side running Grudgekeeper Public.
- **Faction view on Grudges:** our whole side against the other faction, all time, with the top killer of each side. The enemy guild you track is on its own Guild view.
- **Runs next to Grudgekeeper.** It has its own saved variables, commands (`/pgrudge`) and message prefixes.
- **The watched enemy guild is your own choice.** Nobody is an officer of a public channel.
- **Automatic kill orders** need 5 victims in 2 hours (3 in the original), as "us" is a whole server.
- **Public channel settings page:** turn the channel on or off and see how many players were heard lately.
- **Community toasts** start in your zone only, and can be limited to your guild and friends.
- **Anti-spam:** each sender is limited to 30 messages per 10 seconds. `/pgrudge ignore <name>` drops a player and everything they shared.
- **Private communities:** `/pgrudge channel <name>` gives a group of friends a community of its own.

## Commands

- `/pgrudge`: open the ledger
- `/pgrudge options`: settings
- `/pgrudge channel`: channel status. `/pgrudge channel <name>` switches to a private community, `default` switches back.
- `/pgrudge ignore <name>`, `/pgrudge unignore <name>`, `/pgrudge ignored`

## The more players use it, the more useful it is

A kill order only works if hunters see it. Tell your friends!

## Credits and license

- **Grudgekeeper** © 2026 vebjorn, MIT license: https://github.com/vBaustad/Grudgekeeper
- Grudgekeeper Public: public-channel fork, MIT license. The original copyright notice is kept in the LICENSE file.
- Bundled libraries keep their own licenses: LibStub, CallbackHandler-1.0, AceComm-3.0, ChatThrottleLib, LibDataBroker-1.1, LibDBIcon-1.0 and LibForever-1.0.

## Install

Download the latest file from CurseForge, or this repository as a ZIP, and put the `GrudgekeeperPublic` folder in
`World of Warcraft\_forever_\Interface\AddOns\` (the folder must be named `GrudgekeeperPublic`). Restart the game.

## What changed from Grudgekeeper, in the code

The first commit of this repository is Grudgekeeper 1.14.0 as published by vebjorn; the next ones are this fork's.
In short: `Core/Public.lua` (new) joins the hidden channel, sends and receives on it, and holds the anti-spam budget
and the ignore list; `Core/Guild.lua` and `Core/Notes.lua` send and listen there instead of the guild channel;
identifiers, saved variables, prefixes, commands and media paths are renamed so both addons can be installed together.
See `CHANGELOG.md` for every version.

Français : voir [README.fr.md](README.fr.md).

Bugs and suggestions: please open an issue here or comment on the CurseForge page, **not on the original Grudgekeeper's**.
