# ScrapTracker

A World of Warcraft: Forever addon that tracks every junk (grey / Poor quality) item you loot, with counts and vendor value. Scrappie, a little scrap robot, lives on your screen and reacts to each find.

## Install

Copy the `ScrapTracker` folder into your game's `Interface\AddOns\` folder (for Forever: `C:\Games\World of Warcraft\_forever_\Interface\AddOns\`), so you end up with `Interface\AddOns\ScrapTracker\ScrapTracker.toc`.

Or deploy from the repo root with the script. It replaces the game's ScrapTracker folder with a fresh copy and leaves other addons alone:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1
```

Add `-Build` to regenerate the data, lines and images first. If a build step fails, nothing is deployed. Add `-AddOnsPath <folder>` to deploy somewhere else. `-ExecutionPolicy Bypass` applies to this one run only, because Windows blocks scripts by default.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1 -Build
```

After deploying:
- **Code or text changes:** `/reload` in game.
- **New or changed images:** fully restart the game. WoW only loads new texture files on a restart.

## Use

### Junk list
- **Minimap button:** left-click opens the window, and you can drag it around the minimap edge. Hover to see how much junk you've looted and its total vendor value.
- **Window:** lists each junk item with its count, vendor price each, and total value. Click a column header to sort, and click it again to reverse the order. Shift-click a row to link the item in chat. **Reset** clears the list after asking.

### Scrappie
- **Moving:** drag him to move him, and drag his bottom-right corner to resize him (64–320 px). Lock him with `/scrap bot lock`, and mirror him with `/scrap bot flip`. A locked Scrappie lets clicks pass through to the game world.
- **Reactions:** when you loot junk, he changes face for about 3 seconds and says a line about the item in a speech bubble. He judges each find against the most valuable junk (vendor price per item) this character has looted so far, so a few silver thrills a level 5 but not a level 60:

  | Face | Best item so far under 1.5 gold | Best item so far 1.5 gold or more |
  |---|---|---|
  | sad | under 16% of the best, or can't be sold | under 5% of the best, or can't be sold |
  | thumbs down | 16–35% | 5–9% |
  | meh | 36–50% | 10–32% |
  | thumbs up | 51–65% | 33–45% |
  | amazed | 66–90% | 46–75% |
  | super amazed (starry eyes) | 91% and up | 76% and up |
  | in love (heart eyes) | a new best item | a new best item |

  For example, if your best item so far sells for 10 silver, a 5 silver item is 50% and gets meh. Each face starts at its threshold. A **new best item** (worth more than anything looted before, including your very first sellable junk) gets the in-love face and a line like "Wow, that Fine Longsword is the most valuable item we've found so far!" The Balanced War Axe and Bulky Maul always get the in-love face. Resetting the junk list also resets Scrappie's scale.

  Every item has at least two lines for each face, and Scrappie picks one at random each time, never the same one twice in a row. If you loot several items at once, he reacts to the most valuable one. The thinking face is only used in the rare case where an item's price is unknown.
- **Speech bubble:** it resizes to fit each line, wrapping long lines onto more rows, and stays on screen. Longer lines stay up longer.
- **Idle:** he blinks every few seconds, sometimes twice in a row. He never blinks during a reaction.

### Slash commands

| Command | What it does |
|---|---|
| `/scrap` | open or close the junk list |
| `/scrap minimap` | show or hide the minimap button |
| `/scrap reset` | clear the tracked items |
| `/scrap bot` | show or hide Scrappie |
| `/scrap bot lock` | lock or unlock Scrappie's position and size |
| `/scrap bot quiet` | turn speech bubbles off or on |
| `/scrap bot flip` | mirror Scrappie so he faces the other way (handy when he sits on the left side of the screen) |
| `/scrap bot reset` | move Scrappie back to his default spot and size |
| `/scrap bot test <itemID> [best]` | make Scrappie react as if you looted that item (defaults to Balanced War Axe, 13819). Add `[best]` in copper to pretend your best item so far is worth that much, for example `/scrap bot test 1417 1000` |
| `/scrap help` | list the commands in game |

Everything is saved per character (`ScrapTrackerDB`): the junk list, the minimap button position, and Scrappie's position, size and settings.

## How it works

The addon reads your own loot messages (`CHAT_MSG_LOOT`, "You receive loot: ..."), so it counts items looted from corpses, chests and containers. Items bought from vendors, quest rewards and items traded to you are not counted. Junk is detected by the grey item-link colour.

Addons can't go online, so the wowhead data is bundled with the addon:

- **`ScrapData.lua`:** maps each item ID to its vendor price, so the price is known the moment you loot something, even before the game has the item cached. The game's own price replaces it once available.
- **`Lines.lua`:** Scrappie's lines for each of the 825 lootable junk items, at least two per face. Items not in the list (for example, ones added to the game later) get a generic line for their face.

## Customizing

- **Lines:** edit `data/lines/*.txt`, one item and face per line in the form `itemID | face | line 1 | line 2`, where face is `sad`, `thumbsdown`, `meh`, `thumbsup`, `amazed` or `superamazed` (the favourites in `favourites.txt` use `inlove`). Add more lines with more `|` separators. Never use `|` inside a line, because WoW treats it as a formatting code. Lines may use `%item%` and `%price%`. Then rebuild with `python tools/build_lines.py`, which checks that every lootable item has at least two lines for every face. `data/scrappie-lines.md` is a generated page of every item's lines, for review. The new-best lines are shared by all items and live in `NEW_BEST_LINES` in `ScrapTracker/Scrappie.lua`.
- **Images:** put PNGs named `scrappie-<face>.png` in `assets/images/` and run `python tools/convert_images.py`. It resizes them to 512×512 `.tga`, because WoW only loads power-of-two textures. Each image needs a transparent background, and all of them should line up exactly with each other.
- **Tuning:** the settings at the top of `ScrapTracker/Scrappie.lua` control:
  - the percentage tiers (`TIERS`), where the high tiers start (`HIGH_BEST`) and the items he's always in love with (`INLOVE_ITEMS`)
  - how long a reaction lasts (`EMOTION_SECONDS`)
  - the speech bubble (`BUBBLE_SECONDS`, `BUBBLE_MAX_WIDTH`, `BUBBLE_PADDING`)
  - blinking (`BLINK_MIN`, `BLINK_MAX`, `BLINK_SECONDS`, `DOUBLE_BLINK_CHANCE`)

  If you change the in-love items, change `INLOVE_ITEMS` in `tools/build_lines.py` too.

## Project layout

| Path | What it is |
|---|---|
| `ScrapTracker/` | the addon itself: this is the folder that goes into `AddOns` |
| `ScrapTracker/Media/` | Scrappie's faces as `.tga` (generated) |
| `ScrapTracker/ScrapData.lua`, `Lines.lua` | bundled item prices and Scrappie's lines (generated) |
| `assets/images/` | Scrappie's source art (PNG) |
| `data/junk-items.md` | every junk item from wowhead with its sell price |
| `data/lines/*.txt` | Scrappie's lines (source) |
| `data/scrappie-lines.md` | review page of every item's lines, one column per face (generated) |
| `tools/build_data.py` | `data/junk-items.md` → `ScrapData.lua` |
| `tools/build_lines.py` | `data/lines/*.txt` → `Lines.lua` and the review page |
| `tools/convert_images.py` | `assets/images/*.png` → `ScrapTracker/Media/*.tga` (needs Pillow) |
| `tools/deploy.ps1` | copies the addon into the game's AddOns folder |
| `tools/package.py` | zips the addon as `dist/ScrapTracker-<version>.zip` for uploading |

The build scripts need Python 3. Run them from the repo root, or use `deploy.ps1 -Build` to run all three and deploy.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for what changed in each version. When releasing, move the **Unreleased** notes under a new version heading, bump `## Version:` in `ScrapTracker.toc` to match, then run `python tools/package.py`.

## License

ScrapTracker is free software, released under the [GNU General Public License v3.0](LICENSE). You can share and modify it, as long as you release your changes under the same license.
