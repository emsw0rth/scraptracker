# ScrapTracker

A World of Warcraft: Forever addon that tracks every junk (grey / Poor quality) item you loot, with counts and vendor value. **Scrappie**, a little scrap robot, lives on your screen and reacts to each find.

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

## Junk list
- Lists every grey item you've looted, with its count, vendor price each and total value.
- Sort by any column, and click again to reverse the order.
- Item tooltips on hover, and shift-click to link an item in chat.
- Running totals of items looted and their vendor value.
- A minimap button that opens the list and shows a quick summary on hover. Drag it around the minimap edge to move it.
- **Reset** clears the list after asking.

## Scrappie
Scrappie changes face and says a line about the item in a speech bubble every time you loot junk. He judges each find against the most valuable junk your character has looted so far, so a few silver thrills him at level 5 but not at level 60.

| Face | Best item so far under 1.5g | Best item so far 1.5g or more |
|---|---|---|
| Sad | under 16% of your best | under 5% |
| Thumbs down | 16–35% | 5–9% |
| Meh | 36–50% | 10–32% |
| Thumbs up | 51–65% | 33–45% |
| Amazed | 66–90% | 46–75% |
| Super amazed | 91% and up | 76% and up |
| In love | a new best item | a new best item |

For example, if your best item so far sells for 10 silver, a 5 silver item is 50% and gets meh. Items that can't be sold always get the sad face.

- Beat your best item and he falls in love and announces the new record. Your very first sellable junk always counts as a new best.
- He's always in love with the Balanced War Axe and the Bulky Maul.
- Almost 10,000 hand-written lines, with at least two for every face for each of the 825 lootable junk items. He never says the same line twice in a row.
- Loot several items at once and he reacts to the most valuable one.
- He blinks while idle, and you can move, resize (64–320 px), lock and mirror him. A locked Scrappie lets clicks pass through.
- The speech bubble resizes to fit each line, and longer lines stay up longer. The thinking face is only used in the rare case where an item's price is unknown.

## Slash commands
| Command | What it does |
|---|---|
| `/scrap` | open or close the junk list |
| `/scrap minimap` | show or hide the minimap button |
| `/scrap reset` | clear the tracked items (also resets Scrappie's scale) |
| `/scrap bot` | show or hide Scrappie |
| `/scrap bot lock` | lock or unlock Scrappie's position and size |
| `/scrap bot quiet` | turn speech bubbles off or on |
| `/scrap bot flip` | mirror Scrappie so he faces the other way |
| `/scrap bot reset` | move Scrappie back to his default spot and size |
| `/scrap bot test <itemID> [best]` | make Scrappie react as if you looted that item, optionally against a pretend best price in copper (for example `/scrap bot test 1417 1000`; the item defaults to the Balanced War Axe, 13819) |
| `/scrap help` | list the commands in game |

## Good to know
- Counts items looted from corpses, chests and containers. Vendor purchases, quest rewards and trades are not counted.
- Vendor prices for 907 junk items are bundled, so values show up the moment you loot, even before the game has the item cached.
- Everything is saved per character (`ScrapTrackerDB`): the junk list, the minimap button position, and Scrappie's position, size and settings.

## How it works

The addon reads your own loot messages (`CHAT_MSG_LOOT`, "You receive loot: ..."), and detects junk by the grey item-link colour.

Addons can't go online, so the wowhead data is bundled with the addon:

- **`ScrapData.lua`:** maps each item ID to its vendor price. The game's own price replaces it once available.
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
