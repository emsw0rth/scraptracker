# Changelog

All notable changes to ScrapTracker are listed here, newest first.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions match `## Version:` in `ScrapTracker.toc`.

## [Unreleased]

## [1.1.0] - 2026-12-02

### Changed
- Scrappie now judges each find against the most valuable junk your character has looted so far, so his reactions grow with you instead of assuming a max-level character. While your best item is under 1.5g: sad (under 16% of it), thumbs down (16–35%), meh (36–50%), thumbs up (51–65%), amazed (66–90%), super amazed (91% and up). From 1.5g: sad (under 5%), thumbs down (5–9%), meh (10–32%), thumbs up (33–45%), amazed (46–75%), super amazed (76% and up).
- A new most-valuable item makes Scrappie fall in love and announce the new record. The Balanced War Axe and Bulky Maul still always get the in-love face.
- Every item now has at least two lines for every face (almost 10,000 lines), since any item can now get any face.
- `/scrap bot test <itemID> [best]` takes an optional best-item price in copper, and prints which face it picked.

## [1.0.0] - 2026-11-30

### Added
- Four new faces for Scrappie: **thumbs down**, **thumbs up**, **super amazed** (starry eyes) and **in love** (heart eyes).

### Changed
- Scrappie's reactions use new price tiers: sad (can't be sold, or under 5s), thumbs down (5–10s), meh (10–25s), thumbs up (25–50s), amazed (50s–1g) and super amazed (1g and up). He's in love with the Balanced War Axe and the Bulky Maul.
- New lines for the 247 items whose face changed. Every item has at least two lines, and Scrappie never says the same line twice in a row for an item.

## [0.3.0] - 2026-11-30

### Added
- `/scrap bot flip` mirrors Scrappie horizontally so he faces the other way. The setting is saved per character.

## [0.2.0] - 2026-11-30

First public release.

### Added
- **Junk list:** tracks every grey (Poor quality) item you loot, with count, vendor price each and total value.
  - Sort by name, count, price each or total value; click a header again to reverse the order.
  - Item tooltips on hover, and shift-click to link an item in chat.
  - Running totals of items looted and their vendor value.
  - Reset button with a confirmation.
- **Minimap button:** opens the junk list, shows a quick summary on hover, and can be dragged around the minimap.
- **Scrappie**, a scrap robot companion who reacts to each junk loot:
  - Faces by sell price: sad (under 20s), meh (20s to under 40s), amazed (40s and up), thinking (can't be sold).
  - Two hand-written lines for each of the 825 lootable junk items, shown in a speech bubble that resizes to fit the text.
  - Reacts to the most valuable item when you loot several at once.
  - Blinks every few seconds while idle.
  - Movable, resizable (64–320 px) and lockable; a locked Scrappie lets clicks pass through.
- **Slash commands:** `/scrap`, `/scrap minimap`, `/scrap reset`, `/scrap bot` (show/hide), `/scrap bot lock`, `/scrap bot quiet`, `/scrap bot reset`, `/scrap bot test <itemID>`, and `/scrap help`.
- **Bundled vendor prices** for 907 junk items, so values show up the moment you loot, even before the game has the item cached.
- All data and settings are saved per character.

[Unreleased]: https://github.com/emsw0rth/scraptracker/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/emsw0rth/scraptracker/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/emsw0rth/scraptracker/compare/v0.3.0...v1.0.0
[0.3.0]: https://github.com/emsw0rth/scraptracker/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/emsw0rth/scraptracker/releases/tag/v0.2.0
