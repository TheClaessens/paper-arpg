# UI design system

Status: needs-triage

One look for every piece of UI in the game, kept in one Godot Theme so a new screen starts from it instead of styling itself. The look is **Paper cut-out**: every piece is drawn like a Standee, a flat fill with a thick white Cut edge and a hard shadow straight below it. It follows the Paraframe board "Paper ARPG UI" (https://paraframe.app/boards/01m93dr3h50rsw118qegj2agnd): the sheet "Design system · Paper cut-out" and the four "Paper cut-out" screens under today's captures. Each review note on that board says what was decided about it. Settled with the developer on 2026-12-05: Paper cut-out over a tidied Kenney Adventure, and the Skill HUD spec's four choices stay (see Out of scope).

## Why

Today no two pieces of UI share a source. Every scene sets its own colours and font sizes with `theme_override_*`, the font is Godot's default, and three looks meet on one screen: the Kenney UI Pack Adventure panels and banner, the Kenney Mobile Controls icons, and Godot's default buttons and focus box. Each new screen would drift further.

## Requirements

Sizes are in viewport units, the base viewport being 648 tall (about 1.6 units per pt on an iPhone 17 Pro), as everywhere else in the HUD.

1. **One Theme.**
   - `ui/theme/paper.tres`, set as the project's custom theme (`gui/theme/custom`), so every Control inherits it and its type variations show in the Inspector.
   - It holds every colour, font, font size, spacing constant and StyleBox the UI uses. No scene under `ui/` sets a `theme_override_*`; a scene picks a type variation instead.
   - Script constants that are colours today (`CooldownSweep.SHADE`, `SkillTile.CURRENT_TINT`, `PauseMenu.HUD_BEHIND_MENU`, the Dim's colour, the Hint's colour) move into the Theme or go away with the piece they styled.
2. **Colour roles.** Eight, each with one job. Amber and red are never decoration.

   | Role | Value | Used for |
   |---|---|---|
   | Surface | `#F2E6C9` | Slots, tiles, buttons, panels |
   | Surface dark | `#2A2940` | Header strip, empty sockets, bar track |
   | Ink | `#1D1C2B` | Text, icons, every shadow |
   | Ink muted | `#6D6A80` | Hints and captions on a surface |
   | System neutral | `#585B7C` | Pause, Back, disabled |
   | Scrim | Ink at 72% | Dims the game under menus |
   | Amber | `#FFB224` | Selected (the slot being changed), nothing else |
   | Red | `#E5484D` | Health and danger only |

3. **The cut-out recipe.** Every piece: flat fill, a 4-unit white Cut edge, a hard shadow 4 units straight below (8 under panels), no blur, gradients or bevels. Pressed, a piece drops 4 units onto its shadow, which disappears.
4. **Type.** One family, Fredoka (SIL Open Font License), in Medium and SemiBold. Four sizes and no others: title, button, body, caption. Text always sits on a surface, never on the raw game world.
5. **Spacing.** Five steps: 4, 8, 16, 24, 32. 8 inside a piece, 16 between pieces, 24 inside panels, 32 between groups.
   - **Safe-area margin**: 24 on every side, on top of `SafeArea.of(viewport)`, for the HUD and every menu.
   - **Touch target**: at least 72 (44 pt) across. When the art is smaller, the hit area grows, never the reverse.
6. **Shape rule.** The shape says what a control is: round = a Skill slot; hexagon = a Skill to pick (a Skill tile); rectangle = a menu item; a rounded neutral square = a System button (Pause, Back).
7. **Focus.** One style for every focusable control: a 4-unit white outline 4 units out, following the control's shape, with a 2-unit ink edge just outside the white so it reads on a cream surface as on the dark game. It shows only while the last input came from a controller or keyboard, never after a touch or a click.
8. **Signals.** One meaning each, on every screen: amber ring = selected; check badge = the Skill already in this slot; white outline = focus; faded or neutral = unavailable. An empty slot is not faded.
9. **Components**, each state drawn on the sheet:
   - **Skill slot** (`ui/skill_slot_button.tscn`): ready (surface, ink icon), pressed, cooling down (a dark pie unwinding clockwise from 12 o'clock, with the seconds left on top), unavailable (system-neutral fill, dark icon), empty (a dark socket at full opacity; with a plus in the Skill bar view), selected (amber ring outside the Cut edge), focused. Sizes stay the Skill HUD spec's: main slot 84 pt, small slots 54 pt, 118 pt arc.
   - **System button**: Pause (icon) and Back (icon and the word), system-neutral fill, top left inside the safe-area margin. Replaces the round brown corner button.
   - **Menu item**: a rectangle the full width of its panel, Button type centred, at least 72 tall. Normal, pressed, focused, disabled (neutral, flat).
   - **Panel**: surface, title centred on top in title type, 24 padding, 8 shadow. Replaces the Adventure nine-patch and the hanging banner.
   - **Header strip**: full-screen views only. Surface dark, across the top: Back on the left, the title, and one hint on the right as plain caption text.
   - **Skill tile** (`ui/skill_tile.tscn`): a hexagon, icon above the Skill's name. Normal, focused, in this slot (check badge top right), and the Empty tile (dark, with a clear icon and the word "Empty").
   - **Health bar**: Cut edge, red fill on a surface-dark track. When Health drops, the lost chunk shows in surface for 0.4 s, then drops. Under 25% the fill blinks twice a second.
10. **Icons.** One rule for every icon: one source size and import filter, drawn in ink at a fixed share of its piece. The white Mobile Controls icons are modulated to ink.
11. **The four screens**, as the board's "Paper cut-out" frames draw them:
    - **Play**: the Pause button top left, the Skill bar bottom right, the Health bar over the hero. The whole Skill bar sits inside the safe-area margin: the main slot's centre is pulled in until the outermost small slots touch the margin, instead of the main slot sitting hard in the corner.
    - **Pause menu**: the scrim over the game and its Skill bar, a panel titled "Paused" with "Skill bar" then "Resume", Back top left.
    - **Skill bar view**: the header strip (Back, "Skill bar", "Choose a slot to change its Skill"), the scrim, the five slots at full brightness above it, and the focused slot's Skill name on a small label beside the cluster.
    - **Skill drawer**: the Skill bar view's header strip stays, with the hint "Pick a Skill for the main slot". The drawer is a panel on the left under the strip, titled with the slot it changes, holding the Empty tile, then every Skill the player has. The floating hint and the drawer's banner go.

## Out of scope

- The four Skill HUD choices the review questioned, kept as they are: focus starts on "Skill bar", Back stays on the pause menu, the Skill bar stays dimmed behind it, the drawer opens on the left.
- Button prompts and glyph badges, a prompt bar, a Skill detail card, a scrolling tile grid, Skill tag filters, a settings screen.
- The Touch stick's look.
- A Skill that is unavailable for any reason but its Cooldown: the state is designed, nothing uses it yet.

## Open

To settle with the developer before writing code:

1. **Type sizes.** The sheet's sizes (32/20/16/13) were drawn on a 1280×720 page and come out at 20/12/10/8 pt on a phone, too small. A proposal to try on the iPhone: title 40, button 26, body 22, caption 18 units (25/16/14/11 pt).
2. **Hiding focus after a touch or click.** Check whether Godot 4.7 has a project setting for it; otherwise something has to track the last input device and swap the focus StyleBox.
3. **The 24 margin and the Console.** The Pause button moves into the corner where the dev Console's 40-unit button sits (today's 56-unit inset clears it). Move the Console's button, or keep a larger inset on that corner?
4. **Shapes a StyleBox can't draw.** `StyleBoxFlat` draws the round slot, its Cut edge and hard shadow (corner radius half its size, shadow offset with size 0). The hexagon tile, its focus outline and the empty socket's inset don't fit it: draw them in `_draw()`, or as textures the developer makes?
5. **The Health bar lives in the pixelated world.** It's a 3D quad with a shader, drawn at the world's low resolution, where a 4-unit Cut edge is about one world pixel, and the Theme doesn't reach it. Keep it in the world with the colours and Cut edge in its shader, or draw it in the HUD over the Standee?
6. **The drawer's title for a small slot.** The main slot has a name; the four small ones don't. "Slot 2"? Something the glossary names?
7. **Cooldown seconds.** Whole seconds, rounded up? Hidden under one second, leaving only the pie?
8. **Fredoka's files.** The developer downloads them (Google Fonts, OFL) into `assets/fonts/fredoka/` with the licence.
9. **The values themselves.** The colours, Fredoka and the sizes on the sheet were suggested by Paraframe's designer. The developer confirms or changes each before it goes into the Theme.
