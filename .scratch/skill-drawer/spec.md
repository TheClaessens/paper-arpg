# Skill drawer: every Skill in view

Status: built on `claude/skill-drawer` while the developer was away. The orchestrator session designed it, and the developer reviews it on the PR.

## Why

Question 13 of `.scratch/new-skills/spec.md` asked whether the drawer holds ten Skill tiles. It didn't even hold five. Spark's tile, the fifth, sat under the page button, and a tap there opened the focused Skill's page instead of picking Spark.

## What it is now

This replaces the drawer section of `.scratch/ui-overhaul/spec.md`.

- **The tiles:** all ten (Empty, then the nine Skills) lie in a grid of five columns, two rows, all in view with no scrolling.
  - Each tile is 196 × 110. The Skill colour disc (64) sits at the left, with the title and the Skill level stacked to its right.
  - Tiles are 16 apart across and 8 apart down. The "IN SLOT" badge keeps its place at the tile's top left.
- **The page button** leaves the drawer. It sits at the top right of the screen, beside "SKILL BAR", at 236 × 72 (the touch target), with its two lines as before. It is hidden on the Empty tile, and its word follows focus.
- **The Controller hints** move into the drawer's head line, at the right, beside "Pick a Skill for this slot".
- **Positions:** the tray moves up to top 76, and the drawer fills 276–566.
- **Height budget:** 566 is the height inside the safe-area margin on an iPhone 17 Pro in landscape: 648 − 34 (the 21 pt home indicator) − 2 × 24.
- **Focus:** a controller moves through the grid in all four directions, up from the first row into the tray, and down from the tray into the grid. The page button stays outside the focus graph, as Back does: Y opens it from any tile.
