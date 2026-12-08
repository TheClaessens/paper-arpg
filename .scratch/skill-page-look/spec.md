# Skill page: a clean look

Status: **settled** (see "Settled by Claude in the autonomous run").

The developer said of the Skill page: it "needs a more clean design. this paper view with the hexagonals is not working for me", and earlier reports called its layout jumbled. This step changes how the page looks and is arranged, not its rules: everything it does today it still does, with the same keys, buttons and taps. The design pass is `sketch.html` beside this file; screenshots before and after are in `screenshots/` (not committed).

## What was wrong

From `screenshots/before_*.png` (1152 × 648, the base viewport) and `before_iphone_*.png` (1408 × 648):

1. **Every tile looks alike.** Sockets, Supports and Branches are the same blank hexagon with a title cut to its first word or two ("Placehol…", "Projectil…"), so the eye can't tell them apart or read them.
2. **The page changes size and shape with what it holds.** It is as big as its content: it is narrow with the list closed, wide with it open, and with a long list it runs off the bottom of the screen (the faded Supports are cut off in `before_socketed.png`).
3. **Nothing has a fixed place.** The Skill level row, the Sockets and the Fork sit side by side in one row, so the Sockets float right of the `+` button; the list of Supports opens under the Sockets and pushes the Fork's place around.
4. **Three lines say things in three places.** The lock line under the title, the report under the Forks and the focus reading at the bottom; inside a Dungeon a refused Raise says "Changes wait…" twice (`before_locked.png`).
5. **Noise.** Thick white Cut edges and hard shadows on every piece, a cream panel, check badges, a 40-unit "Socket 2" title as loud as the Skill's name, and the Fork heading in small grey type.
6. **No Skills to pick from.** The only way to another Skill is `<` and `>`, so the player doesn't see which Skills they have.
7. **No Character level.** The page shows the points left but not where they come from, which the pause menu shows.

## The layout

The page fills the space under the pause menu's header strip, inside the safe-area margin (left, right and bottom), at every width. It is one flat panel with three columns and a line at the bottom:

| Place | What it holds |
|---|---|
| Left column, 216 wide (`<`, "Skills" and `>` side by side) | `<` "Skills" `>` (Previous and Next, LB and RB), then one button per Skill the player has, the shown one marked as chosen. |
| Top of the right part | The Skill's name; on the right, "Skill level 2. Points left: 2" over the Character level line, then `-` and `+`. |
| Middle column | "Sockets" and the Sockets, two to a row; under them each Fork: its heading ("Fork 1", or "Fork 1: closed until Skill level 2") and its Branches, two to a row. |
| Right column | "Collection" while no Socket is chosen; with one chosen, its title ("Socket 2") and the list for it, two to a row: Empty, the Supports that fit, those that don't (faded), then copies on other Skills (faded). It scrolls when the list is longer than the column, inset 6 so a focused tile's ring isn't cut off. |
| Bottom line | Left: the focused tile read out in full. Right: the one line for why something is refused or what a change took out, and the Dungeon lock. |

The order of the list, the fading, the readings ("…: on Teleport, not Spell") and every refusal text are today's.

## Style

A theme of the page's own, `ui/theme/clean.tres`, set on the page's root. Every type it uses is defined there, so nothing of the paper look reaches into the page.

| Role | Value | Used for |
|---|---|---|
| Panel | `#1B1D22`, corner radius 2, 16 padding | The page |
| Tile | `#2A2D34`; hover `#33363E`; pressed `#24272D`; corner radius 2 | Every tile and button on the page |
| Text | `#E8E9EC` | The Skill's name, tiles, buttons, the refusal line (the Empty tile's word is Muted: it is no item) |
| Muted | `#9A9EA8` | Section headings, the Character level line, the focus reading |
| Accent | `#FFB224` (the game's amber, already "selected") | A 3-unit border inside what is chosen (the shown Skill, the listed Socket, the Branch chosen in its Fork, the Support in the listed Socket); a 3-unit ring just outside what has focus (2 to 5 units out). Nothing else. |
| Faded | the tile at 40% (`SkillPage.DIM`, unchanged) | What can't be chosen |

| Size | Value |
|---|---|
| Skill's name | 40 (title), SemiBold |
| Buttons, Skill buttons, refusal line, Skill level | 22 |
| Tiles, headings, Character level line, focus reading | 18 |
| Touch targets | every tile and button at least 72 tall (44 pt), as the design system asks; the Skill buttons read it from the clean Theme's `Clean` `touch_target` |
| Spacing | 8 between tiles, 8 under a heading and between Forks, 16 between groups, 24 between columns |

No borders but the accent, no shadows, no textures, no hexagons, no new icons: the Skill buttons show each Skill's existing icon. The font stays Fredoka, the game's one family.

## Scope of the style change

The paper look lives in the project-wide theme `ui/theme/paper.tres`, which every screen inherits. Restyling it would restyle the HUD, the Skill bar, the drawer and the map, which are out of scope. So the page gets its own theme, set on its root, and the hexagon tile stays the Skill drawer's: the page's tiles are flat `SkillTile`s (so the page's tests, which find tiles by `SkillTile`, still do). `docs/agents/godot-conventions.md` names the page's theme as the one exception to the single project Theme.

The pause menu changes in one place: it sizes the page to fill the space under its strip, instead of letting it grow with its content. Its header strip, Back and the scrim keep the paper look: the strip is dark, so the dark page sits under it without a clash.

**Still in the old look (the follow-up):** the pause menu (its panel, items, header strip and Back), the Skill bar view and its slots, the Skill drawer and its hexagon Skill tiles, the Pause and Map buttons, the map and Minimap, the Health bar, the Console button, and the Drop's label. A clean look for those means changing `paper.tres` itself, or moving the page's theme up to the project, a step of its own.

## Files

- New `ui/theme/clean.tres`: the page's theme.
- New `ui/skill_page_tile.tscn`: the page's tile, `SkillTile`'s script with its new `hexagon` export off: the Theme's Button styles draw it, and a current tile draws the Theme's `chosen` style instead of the check badge. A scene of its own, not one inheriting `skill_tile.tscn`: the conventions keep scene inheritance for Enemy kinds.
- `ui/skill_tile.gd`: the `hexagon` export.
- `ui/skill_page.tscn`: the new layout; `ui/skill_page.gd`: the Skill buttons, the Character level line, one lock line.
- `ui/pause_menu.gd`: sizes the page; reads the Character level line from the Player.
- `characters/player/player.gd`: `character_level_line()`, the line both screens show.
- `GLOSSARY.md`: Skill tile no longer says the page draws hexagons.
- `docs/agents/godot-conventions.md`: the page's own Theme.
- `tests/test_skill_page.gd`: the Skill buttons and the Character level line.

## Settled by Claude in the autonomous run

The developer asked for this run to settle every choice without asking. Overrule any of them later.

1. **Dark neutral, not cream**: a near-black panel with grey tiles reads as "quiet" and lets the one accent stand out.
2. **Amber is the accent**: the game already means "selected" by it, so it keeps one meaning across screens.
3. **Chosen and focused both use amber, told apart by where**: chosen is a border inside the tile, focus a ring just outside it, so a chosen tile with focus shows both.
4. **No check badge**: the accent border says "chosen" on its own.
5. **Rectangles, two to a row, 72 tall, titles on up to two lines** ending in "…": every title stays readable at the pixelated size, and the bottom line reads the whole of the focused one.
6. **The page fills the space under the strip** so its places never move; the Collection scrolls instead of the page growing.
7. **The Collection has its own column** to the right of the Sockets, so opening it moves nothing else.
8. **A Skill list on the left** as plain buttons with each Skill's icon and title; choosing one shows it, as Previous and Next do. `<` and `>` stay (LB and RB, and the existing taps). The list doesn't scroll: the player has three Skills.
9. **The Character level line goes under the Skill level**, the same words as the pause menu's, from one function on the Player. "Points left" stays in the Skill level line, as the tests read it, so the points show twice on two lines.
10. **One line for refusals**: the lock and the report share the bottom line; when the report is the lock text itself it is hidden, so it reads once.
11. **The pause menu's strip keeps its look** in this step (see Scope).
12. **Branches and Supports have no icon**: they have none today, and drawing one would be content.

## Out of scope

- Any change to what the page does: the rules, the readings, the refusals, the keys.
- The rest of the UI's look (see Scope).
- Scrolling the Skill list; Skill icons on the Sockets; a Skill detail card.
