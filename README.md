# Enemy List

An addon for WoW: Forever, inspired by FFXIV's Enmity List interface.

It lists every enemy fighting you in one movable panel. Each entry shows the enemy's name, level and health, with the debuffs on it underneath: your own damage over time effects, plus crowd control and taunts from anyone.

| Minimal | Forever Default |
|---|---|
| <img src=".github/images/minimal.webp" width="380" alt="The list in the Minimal style: three enemies in combat with flat health bars, debuff bars and time left, and one nearby enemy below"> | <img src=".github/images/forever.webp" width="380" alt="The same list in the Forever Default style, with the game's own metal frames, level boxes and icons"> |

*Screenshots of the addon's sample enemies, taken with EllesmereUI installed. The text may use a different font in your game.*

This is an early version (0.1.0). Some of it has only been tested outside the game, so expect a few rough edges.

## What it shows

- Your debuffs, as duration bars or icons. Bars for common damage over time spells have marks where the damage ticks land, and debuffs flash when they are about to run out.
- Crowd control in the class color of whoever cast it, with a separate color for NPCs.
- Icons for threat, raid marks, quest enemies, elites, rares, bosses and hostile players.
- Nearby hostile enemies that haven't joined the fight, in their own section.
- A mark on enemies that your damage over time effects should finish off. It can also appear on nameplates.

Left-click an enemy to target it. Right-click to target it and open the unit menu, where you can set a raid mark.

## Install

1. Download `EnemyList.zip` from the [latest release](https://github.com/Nimmock/Enemy-List/releases/latest) and extract it.
2. Move the `EnemyList` folder to `World of Warcraft\_forever_\Interface\AddOns\`.
3. Restart the game.

Turn on enemy nameplates. The addon can only see enemies that have one.

## Settings

The first time you log in, you choose a style. You can switch later on the General page.

- **Minimal:** flat bars and icons on a transparent background.
- **Forever Default:** made to match the game's own interface. It uses the game's nameplate and cast bar frames, fonts, raid markers and icons, and the settings window looks like the game's options.

| Command | What it does |
|---|---|
| `/enemylist` | Opens or closes the settings |
| `/enemylist unlock` | Shows sample enemies and lets you drag the list |
| `/enemylist lock` | Locks the list in place |

The minimap button opens the settings too. Right-click it to lock or unlock the list.

You can change sizes, spacing, fonts, textures, frames, borders and every color. There are 15 color themes, including Dracula (the default), Nord, Gruvbox and Catppuccin. Your debuffs can also be colored by spell school.

![The Colors page of the settings window in the Minimal style](.github/images/minimal-settings.webp)

![The Colors page of the settings window in the Forever Default style](.github/images/forever-settings.webp)

## Works with

None of these are required.

- **EllesmereUI:** the list can use its font and accent color, and you can move it in Unlock Mode.
- **Questie:** helps find enemies you need for quests.
- **LibSharedMedia:** if another addon includes it, its fonts and textures appear in the settings.

## Known limits

WoW: Forever hides debuff details, health values and some other combat information from addons. That has a few effects:

- The list can't be sorted by time left, and it can't play a sound when a debuff expires.
- The "will die" mark is an estimate based on your casts and their descriptions. It needs the English client, ignores critical ticks and rogue poisons, and can show up late.
- Class and school colors come mostly from a list of known spells. A spell that isn't on it may get a general color.
- Most changes to how debuffs look apply after combat.

## License

[GPL v3](LICENSE). You can use, change and share this addon, but versions you share must stay open source under the same license.
