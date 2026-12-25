# Enemy List

An addon for WoW: Forever, inspired by FFXIV's Enmity List interface.

It lists every enemy fighting you in one movable panel. Each entry shows the enemy's name, level and health, with the debuffs on it underneath: your own damage over time effects, plus crowd control and taunts from anyone.

<img src=".github/images/list.png" width="396" alt="Mockup of the list: three enemies in combat with health bars, debuff bars and time left, and one nearby enemy below">

*The images on this page are mockups drawn from the addon's layout and colors, with stand-in artwork, icons and fonts. The game will look somewhat different.*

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

- **Minimalist Modern:** flat bars and icons. This is the look in the image at the top.
- **Forever Default:** made to match the game's own interface. It uses the game's nameplate and cast bar frames, fonts, raid markers and icons, and the settings window looks like the game's options.

![Mockup of the Forever Default style in three setups: the default, spell school colors, and icons instead of bars](.github/images/forever.png)

![Mockup of the General page of the settings window in the Forever Default style](.github/images/forever-settings.png)

| Command | What it does |
|---|---|
| `/enemylist` | Opens or closes the settings |
| `/enemylist unlock` | Shows sample enemies and lets you drag the list |
| `/enemylist lock` | Locks the list in place |

The minimap button opens the settings too. Right-click it to lock or unlock the list.

You can change sizes, spacing, fonts, textures, frames, borders and every color. There are 15 color themes, including Dracula (the default), Nord, Gruvbox and Catppuccin. Your debuffs can also be colored by spell school.

![Mockup of the Minimalist Modern style in three looks: spell school colors, the Nord theme with borders, and the Gruvbox theme with icons instead of bars](.github/images/styles.png)

![Mockup of the Colors page in the settings window, in the Minimalist Modern style](.github/images/settings.png)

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
