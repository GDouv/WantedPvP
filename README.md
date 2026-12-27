# Wanted PvP

**World PvP for your whole side, not only your guild.** Who you killed, who killed you and how often, a public
leaderboard, and kill orders with bounties, shared with every player on your side who runs the addon.
For World of Warcraft: Forever (interface 16001).

> **Based on [Grudgekeeper](https://github.com/vBaustad/Grudgekeeper) by vebjorn**, used under its MIT license.
> The ledger, letters, kill orders, sprees, titles, notes, art and sounds are the original author's work. Wanted PvP
> changes how it is shared and adds fair-play rules. Formerly "Grudgekeeper Public". Please report issues here,
> not to Grudgekeeper.

## Install

Put **both** folders of the download in `World of Warcraft\_forever_\Interface\AddOns\`:
- `WantedPvP`: the addon;
- `GrudgekeeperPublic`: only your saved data from Grudgekeeper Public, if you had it. Wanted PvP copies it at your
  first login and says so in chat. After that you can delete this folder.

Coming from Grudgekeeper Public? Delete its old `GrudgekeeperPublic` folder first, then install the download. The
CurseForge app does all of this by itself.

## What it adds to Grudgekeeper

- **Public, not guild.** Everything is shared on a hidden channel the addon joins by itself and keeps out of your
  chat windows. Leaderboard, kill orders, bounties and "Killed us" are your whole side's.
- **Grudges: Faction and Guild.** Our side against the other faction, all time, with the top killer of each side;
  and the enemy guild you track (your own choice: there are no officers on a public channel).
- **Fair play for kill orders.** One open order per player (more gold goes in its pot); a day of rest after an order
  on someone is fulfilled; no order on a player more than 10 levels below you (above you, always); three new orders a
  day; automatic orders last one day. Every client drops orders that break these rules. Hide every order on a player
  for yourself (right-click, or `/wpvp hide <name>`).
- **Bounties for several kills**, up to as many as the target made on one player; each kill pays its part to whoever lands it, shared with the group members who run Wanted PvP.
- **Bounties on trust.** An order's card shows how its poster has paid bounties lately. Owe a bounty for three days
  and you post nothing new and add no gold until it is paid or answered. Paid means the gold went by mail or trade
  from the character that owes it, or the hunter said it came: marking it as paid isn't enough. Don't believe a kill?
  Say "I won't pay" on its card or at the mailbox: it counts on your record and the hunter's, and refusing more than
  half of your bounties in a week (at least 3) stops your posting and backing for a while.
- **The rules on one sheet** (Kill orders, Rules, or `/wpvp rules`), every number read from the rules themselves.
- **Level check.** A player whose level can't be true, or whose score their kills could never make, is hidden by
  itself. Settings, Public channel, Hidden players (or `/wpvp hidden`) lists everyone you hid, to show them again.
- **The War Map for your whole side.** Mine shows the zones you won; Faction shows who on your side holds each zone,
  counting everyone who runs Wanted PvP, on by default (`/wpvp map`).
- **The whole leaderboard.** Everyone who scored is on it, a page at a time, with your own row kept in sight
  (Grudgekeeper shows the top 100).
- **Shame and Kudos notes are yours alone** unless you choose to share them.
- **Its own volume.** One slider for every sound (Settings, Sound), and a play button beside each sound to hear it.
- **Anti-spam.** 30 messages per sender per 10 seconds; `/wpvp ignore <name>` drops a player and what they shared.
- **Private communities.** `/wpvp channel <name>` gives a group of friends a community of its own.

## Commands

- `/wpvp`: open the window. `/wpvp map`: the War Map. `/wpvp options`: settings. `/wpvp help`: every command.
- `/wpvp channel`, `/wpvp channel <name>`, `/wpvp channel default`
- `/wpvp ignore <name>`, `/wpvp unignore <name>`, `/wpvp ignored`
- `/wpvp hide <name>`, `/wpvp unhide <name>`, `/wpvp hidden`
- `/wpvp rules`

## Code

The first commit of this repository is Grudgekeeper 1.14.0 as vebjorn published it. Grudgekeeper 1.15.0 is merged in
as published. 1.16.0, 1.16.1, 1.17.0, 1.17.1, 1.17.2, 1.17.3 and 1.18.1 (with 1.18.0's changes) are imported as
published on the `upstream` branch, with their selected parts ported by hand (not taken: the public board and its
War Map tab, the top-100 leaderboard, orders that never run out, and anything that needs a guild: here everything is
public already, the leaderboard shows everyone, and kill orders last 7 days). The other commits are this project's, so every
change is visible. Main additions: `Core/Public.lua` (the channel, anti-spam, ignore list, level check, old-version
notice), the fair-play rules and refusals in `Core/Guild.lua`, `UI/Rules.lua` (the rules and the hidden players),
`UI/Bounty.lua` (who put gold on a bounty), the data takeover in `Core/Core.lua`, and `_OldData/GrudgekeeperPublic`
(the data-only folder). See [CHANGELOG.md](CHANGELOG.md).

Français : [README.fr.md](README.fr.md).

## License

MIT, see [LICENSE](LICENSE). The original copyright notice (© 2026 vebjorn) is kept. Bundled libraries keep their
own licenses.
