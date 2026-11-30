# Changelog

All notable changes to ScrapTracker are listed here, newest first.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions match `## Version:` in `ScrapTracker.toc`.

## [Unreleased]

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

[Unreleased]: https://github.com/emsw0rth/scraptracker/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/emsw0rth/scraptracker/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/emsw0rth/scraptracker/releases/tag/v0.2.0
