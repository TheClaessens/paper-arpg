# UI overhaul: bold arcade, pencil-drawn

Status: **needs-info**. The look is locked. The developer settled step 01's questions on 2026-12-09 (Q21, Q23, Q39, Q40, Q42, Q43, Q45); the rest wait on the developer, each with a proposed default. The same day seven frames were redrawn in place to match this spec's defaults; the screen sections below follow the redrawn frames.

Every screen of the game gets one new look, made for touch and for a controller: chunky arcade **Stickers** drawn in pencil, on the muted pixel-art world. The UI is bold, but the game stays the loudest thing on screen. The developer locked the look on 2026-12-09 on the Paraframe board "Paper ARPG UI, bold arcade pencil" (id `01m9cqqp10q9ay7qcp166kgvz0`). These are the reference frames:

| Screen | Frame |
|---|---|
| HUD by touch, with a strip of Skill slot states | `frame:cgynlwrh4a` |
| HUD in a fight | `frame:g8i0dzikrg` |
| HUD on a controller | `frame:7v60m07r1k` |
| Pause menu | `frame:rftxr29nd4` |
| Skill bar view and Skill drawer | `frame:n5tad14p66` |
| Skill page | `frame:95bxzz4bxp` |
| Map | `frame:9k782fntop` |

This spec is written so a build session can start without the board. Every value below comes from those frames' CSS. The frames are 1440 × 900 with the game screen inside at 1152 × 648, so one frame pixel is one viewport unit at the base viewport. On a wider screen (the iPhone's 1408 × 648) the pieces keep to their corners, inside `SafeArea.within_margin()`.

The look replaces two earlier ones: the Paper cut-out look of `.scratch/ui-design-system/spec.md` (`ui/theme/paper.tres`, every screen) and the clean look of `.scratch/skill-page-look/spec.md` (`ui/theme/clean.tres`, the Skill page only). The unmerged branch `claude/ui-clean-look`, which made `clean.tres` the one Theme, is superseded. It can be dropped, but this work doesn't delete it.

## What the frames are, and what they are not

- **The frames show what to build, not how.** Build each screen from the project's own pieces (Theme, `SkillSlotButton`, `SafeArea`, the Skill's `icon`), not from the frames' markup.
- **Nothing in a frame is shipped as art or text.** The README rules out AI-generated content, and Paraframe's designer drew the frames. So the icons stay the Kenney icons the game uses today (`kenney_mobile-controls`). The frames' own SVG sword, flame, chevrons, arrows and map glyph are never copied. Their placeholder text ("Throw a ball of fire that bursts on the first Enemy it hits.", "4 modifiers", the Damage number) is never copied either. The colours, sizes and type below are taken as the Theme's defaults, as `.scratch/ui-design-system/spec.md` took its sheet's. The developer tunes them in the Theme editor.
- **A frame shows one moment.** Its tilts and wobbles are the look, not exact angles to match to the pixel.
- **Stand-ins.** The redrawn Skill page carries names, titles, tags and a chosen mark the designer invented; the Skill page section lists them. The game shows its own.

## Shared rules

### 1. One Theme

- `ui/theme/sticker.tres` becomes the project's custom theme (`gui/theme/custom`) and the only Theme. It replaces `paper.tres` and, once the Skill page is rebuilt, `clean.tres` too.
- It holds every colour, font, font size, spacing constant and StyleBox the UI uses. The project's rules stay as they are: no `theme_override_*` in a scene under `ui/`, a script reads colours with `get_theme_color()`, and `tests/test_ui_theme.gd` keeps checking both.
- What a StyleBox can't draw is drawn by the **Sticker**, a scene of its own (rule 3). Its drawing lives in one place, so the pencil (option A, a shader; Q22) is added there without touching any screen.

### 2. Colour roles

| Role | Value | Used for |
|---|---|---|
| Ink | `#14101F` | Every line around a piece, text outlines, the base under a slot or button |
| Cut edge | `#FFFFFF` | The white edge around every Sticker, 3 wide outside the ink line |
| Well | `#221D3B` | Panels, the Health track, pills, the chosen slot's well, the header band |
| Ground | `#2B2548`, stripes `#2F2950` | The ground of every menu screen: 135° stripes, 36 wide |
| Tile | `#3A3466` | Skill tiles, empty Experience pips, a disabled button |
| Tray | `#6E6A9A` | The Skill bar view's row of slots |
| Text | `#FFFFFF` | Text on a dark piece |
| Text muted | `#B9B3E0` | Captions and second lines on a dark piece |
| Text faint | `#8F89B8` | Hints in an empty place ("More … land here"), the Map's Seed |
| Indigo | `#4A3FD0`, light `#7468F0`, dark `#3429A6` | System buttons (Pause, Map, Back), the Skill bar tile, Map rooms (`#3A30AE`, current room `#6257E8`) |
| Yellow | `#FFC61A`, light `#FFE873`, dark `#E58F00` | The Attack's Skill colour |
| Focus | `#FFCF26` | The focus outline, nothing else |
| Green | `#46E04F`, light `#8DF77C`, dark `#27B93C` | The player's Health, the primary action (Resume), the A hint, the "IN SLOT" badge |
| Red | `#FF3B4E` | Enemies on the maps, Enemy Health, the lost-Health edge, the B hint |
| Purple | `#B05CFF`, light `#CF98FF`, dark `#8436CF` | Character level, Experience, Points, Skill level |
| Teal | `#1FC9B0`, light `#7BEBD8`, dark `#0E9683` | The Map tile |
| Skill colours | Attack `#FFC61A`, Fireball `#FF6A1F` (light `#FF9E57`, dark `#D43F0E`), Teleport `#22BDFA` (light `#84E4FF`, dark `#0B8AD0`) | Rule 9 |

Every coloured face has a light and a dark tone. The light tone is a 5-unit band along the top inside the ink line, the dark tone a 7-unit band along the bottom (9 on menu buttons). Yellow means the Attack and focus, nothing else. The amber "selected" ring of the old look goes: what is chosen is told by a white face or a well (Skill bar view, rule 10 of the screens below).

### 3. The Sticker

Every piece is a die-cut Sticker: a flat saturated face, a 4-unit Ink line, then a 3-unit white Cut edge outside it. There is no offset shadow, no glow, no blur and no gradient.

- **Base.** A slot or a menu button stands on a hard Ink base that shows below its face: 7 units under a small slot, 10 under the main slot and a menu button. The base is hatched (rule 4).
- **Wobble.** On big shapes (panels, buttons, slots, the Map's rooms) the edge wobbles slightly, as if cut by hand. In the frames this is noise displacement: frequency 0.03 to 0.05, 2 octaves, displacement 3 to 7 units (stronger on slots and the Pause and Map buttons, gentler on panels, text plates and the Health bar).
- **Crisp text.** Text, digits and icons never wobble. The wobble lives on a plate behind them, so every Sticker that holds text is a plate under its content.
- **Tilt.** Pieces sit at small tilts: the HUD's status group shares −2°, menu panels and tiles sit between −1.5° and +1.6°, titles at −3° to −4°, pills at ±3°. A tilt is drawn only: hit areas and focus navigation stay upright rectangles (Q42).
- **Speckle.** Menu screens carry a faint scatter of dots over everything, white and Ink at 10 to 50%, 1 to 3 units across. It is decoration, and it takes no input.

### 4. Hatching

Pencil shading on the lower part of a face: Ink stripes at 32% opacity, 2 wide, 6 apart, at −58° (−103° on the diamond). They cover the face below a slanted line, from 68% of the height on the left to 52% on the right; on the diamond, the lower-right corner. Bases are hatched more densely (Ink 3 wide, then Ink at 25% for 2.5). An empty slot is a faint hatched base with no face. The Map's rooms are hatched all over (Ink at 30%, 2.5 wide, 8 apart, 32°). Q22 decides how the wobble and the hatching are made.

### 5. Type

Three families, all under the SIL Open Font License. The developer downloads each into `assets/fonts/<family>/` with its licence file, which ships with the game. Fredoka is there already. Q23 asks whether all three stay.

| Use | Face | Size |
|---|---|---|
| Screen titles, all capitals ("PAUSED", "SKILL BAR", "MAP", the Skill's name on its page) | Bowlby One | 68 (Pause menu, Skill page); 56 (Skill bar view); 48 (Map) |
| Big HUD numbers (Health), Points, stat numbers | Bowlby One | 48 (HUD Health); 34 to 40 (cards and pills) |
| Small tags, all capitals on a pill ("MAIN", "SLOT 2", "IN SLOT", "LEVEL 1", "POINTS", "LV", button badges) | Bowlby One | 13 to 18 |
| Headings and names ("Main slot", "Fireball page", a Skill's name on its card, stat values) | Lilita One | 22 to 40 |
| Slot seconds on cooldown | Lilita One | 50 on a small slot, 66 on the main slot |
| Labels, body, captions, hints | Fredoka SemiBold / Medium | 28 (menu tile labels), 22 (body, hints), 18 (captions), 16 (Drop titles) |
| Resume | Fredoka SemiBold | 56 |

White text on a dark piece and on the world carries an Ink outline: 6 to 7 units for titles and big numbers, 4 to 5 for small text on the world. Titles also carry a white Cut edge outside the Ink. Dark Ink text sits on white, yellow, green and purple.

### 6. Spacing, safe area and touch

- The safe-area margin stays 24, on top of `SafeArea.of(viewport)` (the Theme's `safe_margin`).
- Touch targets are at least 72 across. The Pause, Map and Back buttons are 72 × 72 with a 16-unit corner radius.
- The hint row sits 30 in from the right and 24 up from the bottom.

### 7. Focus

The one focused item on a screen has a thick yellow outline hugging its shape: 6 units of Focus yellow, 10 units out from the piece, with 4 units of Ink on either side of the yellow. On a slot or tile it hugs the base too. Nothing else marks focus: no white outline, no brackets, no arrow. The rule from the design system stays: focus shows only while the last input was a controller or a key, so a screen opened by a tap calls `grab_focus(true)`, and a piece that draws its own focus checks `has_focus(true)`. The old white-and-ink `Paper` `focus` style goes.

### 8. Back

A square Indigo button, 72 × 72, top left inside the safe-area margin, with only a left arrow (the Kenney arrow, mirrored, as today) and no word. It shares the screen title's tilt. Back, Esc, Start and B step back one level, as today.

### 9. Skill colour

Each Skill owns one colour, with its light and dark tones: Attack yellow, Fireball orange, Teleport cyan. A Skill's slot face, its Skill tile's icon disc, its page's header disc and its cooldown wedge use it. Where it is stored is Q24. Whether Drops take it is Q25.

### 10. Controller hints and the device in use

- **Device in use.** The game tracks whether the player is on a controller or on touch, from the last input: a controller button, or a stick pushed past half way, means a controller; a touch or a mouse click means touch. A key press doesn't change it. When it changes, every screen swaps at once. Where this lives is Q40.
- **On a controller:** each Skill slot carries its **Button badge**, the Pause and Map buttons give way to small hints ("START Pause", "BACK Map"), and every menu screen shows its **Controller hints** at the bottom right.
- **On touch:** no badges and no hints. The Pause and Map buttons show.
- A **Controller hint** is a 36-unit disc in the button's colour (A green, B red, Y yellow) with a 4-unit Ink line and the letter in Ink (Bowlby One 16), then the word (Fredoka SemiBold 22, white). Hints sit in a row with 22 between them.
- A **Button badge** is a small white pill with a 3-unit Ink line and the button's name in Ink (Bowlby One 18), 34 tall, at the slot's lower right; on the main slot 42 tall, centred under it. The name is read from the slot's action in the input map, never written in the scene (Q20).

### 11. Skill slot states

Told apart by shape, not tone. The same states on the main slot (a rounded diamond, 108 square turned 45°, corner radius 24) and the small slots (88 discs):

| State | How it looks |
|---|---|
| **Ready** | The full face in the Skill colour on its hatched base, the Skill's icon in white with an Ink edge (46 on a disc, 72 on the diamond), the lower face hatched. |
| **On cooldown** | The face sinks 4 units (5 on the diamond) and turns dark (stripes `#1F1A38` and `#2B2548`), the icon hides, and the seconds left sit in the middle (whole seconds rounded up, none under one second, as today). A wedge in the Skill colour shows the share of the Cooldown done, growing clockwise from 12 o'clock, edged in white at both ends: none as the Cooldown starts, so the face is all dark, and the whole face as the Skill comes ready (Q28; changed in the refinement round, awaiting the developer's confirmation). |
| **Just came off cooldown** | For a moment (Q27): the face rises 5 units and turns to its light tone, the icon grows to 112%, and three short white spark ticks with Ink lines stand on the rim, upper right. Replaces today's white flash. |
| **Held** | While a finger or a button holds the slot (Q26): a small face (74% across) sunk into its full hatched base, in a darker shade, with no Cut edge. Replaces today's press-in. |
| **Empty** | No face and no base: a faint hatched disc or diamond (Ink stripes at 36% and 12%) with a 3-unit Ink line at 62%, sitting 7 units low. Over a dark tile, the stripes and line are white at 16%, 4% and 34%. |

The unavailable state stays designed-only (Q30). The touch area of the main slot stays a circle around its centre, as the design guide asks.

## Screens

### HUD by touch (`frame:cgynlwrh4a`, `frame:g8i0dzikrg`)

**What is on it**, over the world, inside the safe-area margin:

- **Top left: the Pause button** (72 × 72, Indigo, pause icon, tilted −2°) at the corner. It stands alone.
- **Beside it, the status group**, sharing one −2° tilt:
  - The **Level badge**: a 66-unit Purple disc, "LV" over the Character level (Bowlby One 15 and 28), 96 to the right of the Pause button's left edge, 16 lower.
  - The player's **Health**: a bar 270 × 46, skewed −12°, corner radius 9, on a Well track, filled Green (light band above, dark below) by Health's share of its maximum, with Ink ticks every tenth. The chunk just lost shows white with a 4-unit Red edge at its right end, for a moment, then drops (today's 0.4 s). On top of the bar's left end, the Health as a number in Bowlby One 48 (Q3). It starts 178 from the Pause button's left edge.
  - The **Experience bar** under the Health: a 34-tall Ink plate with five pips (22 × 14, Tile, filling Purple) and "0 / 5" in white (Bowlby One 17), with no word after it (Q5, Q6).
- **Top right: the Map button** (72 × 72, Indigo, map icon, tilted 3°) at the corner, and **the Minimap** to its left, only in a Dungeon. The Minimap is upright (not tilted), in a 274 × 172 box whose left edge is 818 from the screen's left on the base viewport; the player's arrow sits at (142, 91) in it, and the map is solid out to 44 units from the arrow and fades out by 80, which stands for its Fog of war fade at Map reach (Q16, Q18).
- **Bottom right: the Skill bar.** The main slot is a diamond. The fan keeps today's geometry (`fan_radius` 190, `fan_spread` 110°), pulled in until the outermost slots touch the margin. Small slots sit at small tilts (Slot 2 −4°, Slot 3 +3°).
- **In the world, not the HUD:** Health bars over Enemies (step 05) and Drops (step 10).

**States:** in play; in play while touch or a controller is in use (the next screen); in a Dungeon or not (Minimap and Map button only in a Dungeon); a fight (Health dropping, the lost chunk, a Skill on cooldown).

**Touch:** as today. The Touch stick, slot taps, drags and holds, a second finger on a slot or the Map button while the thumb holds the stick. Tapping the Level badge or Health does nothing.

**Controller:** as today. The slots fire from their buttons, and Start pauses.

**What changes from today's `ui/`:**

- The Health bar over the player's Character goes, and the player's Health moves into the HUD, joined by the Level badge and the Experience bar, which the HUD doesn't show today (Q1, Q2). This needs a new scene, the status group, under `HUD` in `scenes/game.tscn`. It reads the player's `Health` and `CharacterLevel` by signal.
- `SkillSlotButton` takes the new shapes and states. The pencil shader draws the coloured wedge on the slot's Sticker instead of today's dark pie.
- The main slot grows from a 136 disc to a 108 diamond (153 corner to corner).
- The Pause button stays where it is. Today it is the pause menu's corner button, which also turns into Back; on menu screens Back becomes each screen's own (rule 8). The Map button stays in `MapHud`.
- The Map button shows while touch is in use, instead of from the first touch on (Q41).
- The Console button keeps its debug-build-only behaviour (Q21).

### HUD on a controller (`frame:7v60m07r1k`)

The same HUD, with three changes while a controller is in use (rule 10):

- Each Skill slot carries its Button badge. Read from `project.godot`, today's bindings are main slot A, Slot 2 X, Slot 3 Y, Slot 4 B and Slot 5 RB. The frame draws the same.
- The Pause button gives way to a small hint at its place: a white key chip "START" (Bowlby One 12, 3-unit Ink line, radius 8) over the word "Pause" (Fredoka SemiBold 18, white, 4-unit Ink outline).
- The Map button gives way to a "BACK Map" hint under the Minimap's right end, and the Minimap moves right into the corner the Map button left. The map action moves to the controller's Back button (Q19).

### Pause menu (`frame:rftxr29nd4`)

**What is on it:** a full-screen menu screen. The game is hidden, not dimmed (Q11).

- The Ground (rule 2), with a Well band across the top behind the title, tilted −2°.
- **"PAUSED"**, top left, Bowlby One 68, tilted −3°. There is no Back: the screen is the first level, and B resumes.
- **The Seed**, top right, on a Well pill tilted 3°: "Seed" (Fredoka SemiBold 20, Text muted), then the number (Bowlby One 24, white). Hidden for a Level with no Seed, as today.
- **The Character card**, left, 380 × 420, a Well plate tilted −1.5°:
  - Its head: a 104-unit Level badge, then "Character" (Fredoka SemiBold 34, white, Ink outline) over "Character level 1" (Fredoka Medium 20, Text muted; Q7, as the redrawn frame has it).
  - Then two stat rows on Ground plates: "Experience" with five pips and "0 / 5" (Bowlby One 40); "Points" and "0". This replaces today's one line, `Character level 2 · Experience 3 / 10 · Points 1`.
- **The menu tiles**, right, Stickers on hatched bases, corner radius 22:
  - **Resume**: Green, 668 × 160, a white play triangle (Kenney's, if the pack has one; Q46) and "Resume" (Fredoka SemiBold 56).
  - Under it, two tiles 326 × 244, 16 apart: **Skill bar** (Indigo, the player's slotted Skills as small slots) and **Map** (Teal, a small Minimap of the Dungeon). There is no Skill page tile (Q8, as the redrawn frame has it).
- **Controller hints:** A "Select", B "Resume".

**States:** inside a Dungeon or not (Seed shown or hidden; Map tile, Q9); controller or touch (hints and focus).

**Touch:** tap a tile to open its screen; tap Resume to resume.

**Controller:** focus starts on Resume (Q10). The D-pad moves between tiles, A opens one, and B, Start or Esc resumes.

**What changes from today's `ui/`:** today's small panel over the dimmed game, titled "Paused", with "Skill bar" and "Resume" and a text line under them, becomes this full screen. The corner button's role as Back moves to each screen's own Back (rule 8). The Map tile is new: it opens the Map (see Map and Minimap below).

### Skill bar view and Skill drawer (`frame:n5tad14p66`)

**What is on it:** a full-screen menu screen (Q31).

- Back, top left, and "SKILL BAR" beside it (Bowlby One 56, tilted −3°).
- **The tray**, a Tray-coloured Sticker across the screen (1098 × 194, top 106), holding the five Skill slots in a row: the main slot in a cell 220 wide, then Slot 2 to Slot 5 in cells 200 wide, 16 apart. Each cell has its tag pill at its top left ("MAIN", "SLOT 2" … "SLOT 5": Bowlby One 13, white on Ink, tilted ±2.5°; Q32, as the redrawn frame has it) and the Skill's title under the slot (Fredoka SemiBold 22; "Empty" in Ink at 72% for an empty slot). The slots are drawn as in play (Ready or Empty), without Button badges.
  - **The chosen slot** (the one the drawer is open for) sits in a Well with an Ink line and white Cut edge, tilted −2°, its tag pill turned white with Ink text. A white triangle under its cell points down into the drawer.
- **The Skill drawer** under the tray (1098 × 256, top 320, a Well Sticker):
  - Its head: the chosen slot's name, "Main slot" or "Slot 2" … "Slot 5" (Lilita One 28), then "Pick a Skill for this slot" (Fredoka Medium 18, Text muted).
  - A row of **Skill tiles**, 184 wide and 166 tall, 26 apart, each a Tile-coloured Sticker on an Ink base, tilted between −1.4° and +1.6°. The Empty tile first (an empty disc, "Empty"), then every Skill the player has: its Skill colour disc with its icon, its title (Fredoka SemiBold 22) and its Skill level, "Skill level 2" (Fredoka Medium 18, Text muted; Q33, as the redrawn frame has it).
  - **The Skill already in the slot** has a white face with Ink text and an "IN SLOT" badge at its top left (Green, Bowlby One 13, Ink text, tilted −6°). It is not focus: focus is only the yellow outline.
  - **The page button** at the end of the row (206 wide, 124 tall), in the Skill colour of the Skill it opens, with Ink text: "<Skill> page" (Lilita One 22) and a right arrow, over the Skill's Skill level (Fredoka SemiBold 18). It opens that Skill's Skill page (Q35).
- **Controller hints:** A "Pick", B "Back", Y "<Skill> page".

**States:** the drawer open for one slot (always, Q31); the slot full or empty; which tile has focus; on a controller or not.

**Touch:** tapping a slot in the tray moves the drawer to it. Tapping a tile puts that Skill in the slot, or empties it, and focus (hidden) moves to that tile. Tapping the page button opens the Skill page. Back returns to the pause menu.

**Controller:** focus starts on the tile of the slot's current Skill (the Empty tile for an empty slot). Left and right move along a row, up and down between the tray and the drawer. A on a slot moves the drawer to it; A on a tile picks it; Y opens the focused tile's Skill page; B returns to the pause menu.

**What changes from today's `ui/`:** today the view is the HUD's own Skill bar (`SkillBarHud.set_editing()`) over the dimmed game, with a left-hand drawer of hexagon tiles that opens on choosing a slot and closes on picking. That goes. The view becomes a scene of its own with its own row of slots, so `SkillBarHud` loses `set_editing()`, `ring()`, `focus_slot()` and `slot_chosen`, and `SkillSlotButton` loses its editing `Button`. The Skill tile becomes a rectangle with a disc, no longer a hexagon, and the check badge becomes the white face and "IN SLOT". The drawer's "Skill page" item becomes the page button.

### Skill page (`frame:95bxzz4bxp`)

Redrawn on 2026-12-09 with the page's real content. It is a full-screen menu screen for one Skill, opened from the Skill bar view's page button. There is no list of Skills and no Previous or Next, by the developer's note on the board.

**What is on it** (the frame shows Fireball inside a Dungeon, with the lock on the read-out line, Socket 2 chosen and focus in the Collection; Q52):

- **Header.** Back, then the Skill's title in capitals ("FIREBALL", Bowlby One 68, tilted −3°). Top right, the Purple **Points** pill: "POINTS" (Bowlby One 15, Ink) and the points left (Bowlby One 34, white, Ink outline), 60 tall, tilted 3°.
- **Left: the Skill panel**, 272 × 388 at (24, 120), a Well plate tilted −0.4°:
  - The Skill's colour disc (97 across) beside its title (Lilita One 32, Ink outline) and a white chip with the slot it sits in ("SLOT 3", Bowlby One 12).
  - The **Skill level**: a 72-unit Indigo **−** button and **+** button either side of "Skill level" (Fredoka Medium 16, Text muted) over the number (Lilita One 44). A button that can't be pressed is faded to 40% (the frame fades **+** with no points left).
  - Two stat boxes, 72 tall on a darker plate (`#15121F`): "Cooldown" "4 s" and "Damage" "30", read from the Skill's own numbers.
- **Middle: Sockets and Forks**, 368 wide at (320, 120). Each group has a heading (Lilita One 24) with a caption on the right (Fredoka Medium 16, Text muted), and its tiles two to a row, 16 apart:
  - **Sockets**: one tile per Socket, 92 tall: a 20-unit token, a "SOCKET 1" tag pill, then the Support in it (Fredoka SemiBold 16) or "Empty" (Text muted) with a dashed token.
  - **Fork 1**, captioned "Choose one Branch": a tile per Branch, 72 tall, its name in Fredoka SemiBold 18.
  - **Fork 2**, captioned "Closed until Skill level 3": its Branches faded to 40%.
  - **Chosen** (the Socket whose list is open, the Branch chosen in its Fork): a Tile-coloured face with a white Cut edge and a white 30-unit tick badge at the top right (Q48).
- **Right: the Collection for the chosen Socket**, 416 wide at (712, 120): a heading with the Socket's name ("Socket 2") and the caption "Collection", then tiles two to a row, 104 tall, 16 apart, scrolling with a 10-unit scroll bar at the right. Each tile: a token and a tag pill (Q49), then the Support's title. In order: the "Empty" tile (a dashed token, the tag "NOTHING"), the Supports that fit (tag "FITS"), then those that don't, faded to 40%, each tagged with why ("NOT MELEE", "NOT MOVEMENT", "ON ATTACK").
- **Bottom: the read-out line**, 1104 × 44 at (24, 524), a Well plate: on the left the focused tile read out in full with its token ("Fireball burns the Enemy for 3 seconds" and "Fits Socket 2" in Text muted); on the right the one line for a refusal or the Dungeon lock, with a lock icon ("Changes wait until you leave the Dungeon", `#E4E0FA`).
- **Controller hints:** A "Select", B "Back".

**States:** outside a Dungeon (changes allowed) or inside (look only, the lock on the read-out line); no Socket chosen, or one chosen with its Collection open (Q50); points left or none; each Fork open or closed; what has focus.

**Touch:** tap − or + to change the Skill level, a Branch to choose it, a Socket to open its Collection, a Collection tile to put that Support in the Socket (or empty it). Back steps out: the Collection first, then the page, back to the Skill bar view.

**Controller:** the D-pad moves between tiles and buttons, A chooses, B steps out as Back does.

**What changes from today's `ui/`:** the rules, the readings and the refusals stay today's (`.scratch/skill-page-look/spec.md`, "The layout"): the page keeps its three columns and its bottom line, in the new look, under its own header instead of the pause menu's strip. The list of Skills and Previous and Next (LB and RB) go. The Skill's name, the Skill level line and the Character level line become the panel and the Points pill (Q51). The amber chosen border becomes the white edge and tick (Q48). `clean.tres` goes, and the page uses the project Theme.

**Stand-ins on the frame, never to ship as drawn:** the Branch names ("Bigger burst", "Two smaller balls", "Longer burn", "Faster flight"), four Support titles ("Projectiles fly 20% faster", "Attack hits Enemies around you", "Teleport leaves fire behind", and "Fireball burns the Enemy for 3 seconds" where the game has no such Support), the Collection tags ("NOTHING", "FITS", "NOT MELEE", "NOT MOVEMENT", "ON ATTACK"), and the white edge with a tick for "chosen". The page shows the game's real Branches and Supports; the tags and the chosen mark are Q48 and Q49.

### Map and Minimap (`frame:9k782fntop`, and the HUD frames)

**The Map, as drawn:** a full-screen menu screen with Back and "MAP" (Bowlby One 48), the Seed top right (Fredoka Medium 18, Text faint), a legend bottom left and the hint B "Back".

- The ground is `#1C1833` with a faint grid of white lines at 3.5% along the two ground diagonals (±26.6°, 48 apart).
- The Dungeon is drawn as on today's overlay, turned with the camera and centred on the player's Character. The floor is one joined Indigo piece (`#3A30AE`), hatched, with the room the Character is in lighter (`#6257E8`). The walls are a white Cut edge (15 wide) over an Ink line (8 wide), wobbled, with a thin Ink rim outside the Cut edge, as the HUD frames draw it, so the edge reads over a light world on the Minimap (refinement, 2026-12-09).
- The player is a white arrowhead with a 4-unit Ink line. Enemies are Red dots (17 across) with a 4-unit Ink line.
- Enemies show only near the player, within Map reach (Q14). There are no "?" markers (Q13).
- The legend sits on a Well pill: "You" (the arrow) and "Enemy" (a dot) (Q15).

**The Minimap, as drawn:** the same drawing at the HUD's top right, upright, fading out around the player (see "HUD by touch").

**States:** in a Dungeon only; Explored or not; the current room; Enemies within Map reach; touch or controller (the Minimap's place and its hint).

**Touch:** the Map button opens the Map; Back closes it. Today the Map button turns the Map overlay on and off while play goes on (Q12).

**Controller:** the Back button (today L3) opens the Map (Q19); B closes it.

**What changes from today's `ui/`:** today's Map overlay is drawn over the running game with no title, Back or legend, its floor fill only on the current room's cells (Ink at 14%), and the other rooms at half strength with no fill. The Map becomes a menu screen (Q12). Floors become Indigo and hatched, the current room lighter, on both maps (Q17). The Minimap grows from 218 × 137 to 274 × 172 and keeps its Fog of war fade (Q16). `MapView` keeps its projection and its Explored cells. The latched Map button (`SystemButtonLatched`) goes if the Map becomes a screen.

### In the world: Health bars over Enemies, and Drops

The HUD frames also draw two pieces that live in the world, not under `ui/`:

- **Health bars over Enemies** (`characters/health_bar/`): small, upright and Red with an Ink line, about 44 × 8 on screen, with no white Cut edge, so they never look like the player's big green tilted bar. The lost chunk and the low-Health blink keep their rules (Q38).
- **Drops** (`props/drop.tscn`): a small square token (32, corner radius 8, tilted 9°, 4-unit Ink line, white Cut edge) on a hatched ellipse of shadow (48 × 14), with the Support's title on a Well pill above it (Fredoka SemiBold 16, a 12-unit dot in the token's colour before it). The redrawn frames draw every token and dot white (Q25), and each title above its own token, shown only where it covers no other Drop's token or title (Q44). The look draws over the world, so while a wall, a prop or a Character stands between the camera and the Drop, the whole look (token, shadow and title) fades to 40% (`Drop.FADED`), picked by the developer (2026-12-09).

## The pencil technique: options

The wobbling cut edge and the hatching can't be drawn with `StyleBoxFlat`, which draws straight edges, flat fills and one border. Three ways to make them follow. **The developer picked A, a shader written as code (Q22, settled 2026-12-09).** B and C stay below for the record. Whichever is picked lives in the Sticker (shared rule 3), so a screen built before the choice takes it up unchanged.

| | How | Cost to build | Cost to keep | What it gives |
|---|---|---|---|---|
| **A. A shader, written as code** | A `canvas_item` shader on each Sticker plate: it moves the plate's edge pixels by a noise texture (Godot's own `NoiseTexture2D` with `FastNoiseLite`, made at run time, so it isn't AI art) and draws the hatching as stripes from the pixel's position. The plate is drawn inset, so the wobble has room to spill out of its rect. The Map's rooms use the same shader on their `_draw()` polygons. | One shader of roughly 40 lines, a `ShaderMaterial` per plate kind, and a test that every Sticker carries it. The developer learns a shader language (there is one shader already: `map_fade.gdshader`). | A plate can't take its look from the Theme (a Theme holds no material), so its material is set in the Sticker scene. Every Sticker is a node of its own. | The closest match to the frames. Wobble and hatching are tunable numbers (frequency, strength, stripe width), the same on every screen and size. |
| **B. Textures the developer draws** | The developer draws in pencil, by hand, white plates for each shape (rounded rectangle, disc, diamond, pill) and a hatch tile, scanned or drawn in a paint program, into `assets/ui/pencil/`. The Theme uses them as `StyleBoxTexture` nine-patches, tinted to each colour role. | A day or two of drawing for the developer. Little code: StyleBoxes in the Theme, and a `TextureRect` hatch on a few pieces. | A new shape is a new drawing. A nine-patch stretches its middle, so a long edge repeats or stretches its wobble. | A truly hand-drawn line, the developer's own. Every piece keeps its look in the Theme, and screens set no material. |
| **C. Flat, without the wobble** | `StyleBoxFlat` for the faces and Ink lines, the existing layered StyleBox (`ui/theme/style_box_layers.gd`) for the white Cut edge, and hatching as a small tiling texture drawn by code (a few lines in `_draw()`) or left out. | The cheapest: Theme StyleBoxes only. | None beyond today's. | The colours, shapes, tilts and type of the look, without its pencil. It can ship first and take A or B later, since the Sticker is the one place to change. |

Build step 01 builds C, as the foundation every screen stands on. Step 02 adds A on top of it.

## Open questions

Each has a proposed default. "State": **Settled** means the developer confirmed the default; **Frame matches** means the redrawn frames now draw the default, which still needs the developer's word; **Open** means neither. "Blocks" names the build steps that wait on it.

| # | Question | Proposed default | State | Blocks |
|---|---|---|---|---|
| Q1 | The frames move the player's Health from over the Character to the HUD's top left, joined by a Level badge and an Experience bar. Does the player's Character still show a Health bar over its Standee? | Follow the frames. The player's Health shows only in the HUD, and its Character has no Health bar. Enemies keep theirs. | **Settled** (2026-12-09) | 04, 05 |
| Q2 | Today a Health bar shows only while Health is below its maximum. Does the HUD's Health show at full? | Always shown: it is the HUD, not a bar over a Character. | **Settled** (2026-12-09) | 04 |
| Q3 | The Health number: Health is not always whole. | Rounded up, so a living Character never reads 0. | **Settled** (2026-12-09) | 04 |
| Q4 | Today the Health bar blinks under 25%. Does the HUD's? | Yes, the Green fill blinks twice a second under 25%, as today. | **Settled** (2026-12-09) | 04 |
| Q5 | The Experience bar read "0/5 XP" in the first frames. The glossary avoids "XP" and "exp". | "0 / 5" with no word: the Purple colour and its place under Health say what it is. | **Settled** (2026-12-09) | 04 |
| Q6 | The frames draw five pips, but Character level *n* needs 5 × *n* Experience. | Always five pips, each a fifth of the way to the next Character level. A pip fills only when whole. | **Settled** (2026-12-09) | 04, 06 |
| Q7 | The Level badge reads "LV 1"; the first Pause frame's card read "Level 1". The glossary says Character level in full. | The badge keeps "LV", too small for more. Every line of text says "Character level 1". | **Settled** (2026-12-09) | 04, 06 |
| Q8 | The first Pause menu frame had a "Skill page" tile. A Skill page belongs to one Skill, so a bare tile is unclear. | Leave it out. Keep Resume, Skill bar and Map. The Skill page opens from the Skill bar view. | **Settled** (2026-12-09) | 06 |
| Q9 | The Map exists only in a Dungeon. What does the Map tile do elsewhere, such as in the sandbox? | Shown faded and skipped by focus, so the layout never moves (faded means unavailable). | **Settled** (2026-12-09) | 06 |
| Q10 | Focus on opening the pause menu: the frame puts it on Resume; the design system kept it on Skill bar. | Resume, as the frame draws it. | **Settled** (2026-12-09) | 06 |
| Q11 | The menu screens hide the game behind an opaque Ground; today a scrim dims it. | Follow the frames: an opaque Ground on every menu screen. | **Settled** (2026-12-09) | 06, 07, 08, 09 |
| Q12 | The frames draw the Map as a full-screen menu screen with Back; today it is the Map overlay, over the running game. Which is it? | Follow the frames. The Map is a menu screen that pauses the game. It opens from the Map button, `toggle_map` and the pause menu's Map tile, and Back returns to where it was opened from. The Map overlay and its latched button go. | **Settled** (2026-12-09) | 09 |
| Q13 | The first Map frame drew "?" markers at exits not yet seen: new behaviour. | Out of scope. No "?" markers, and no "Not seen yet" in the legend. | **Settled** (2026-12-09) | 09 |
| Q14 | The first Map frame drew Enemies in rooms far from the player. Today a map shows only Enemies within Map reach. | Keep today's rule: only within Map reach. | **Settled** (2026-12-09) | 09 |
| Q15 | The Map's legend. | "You" and "Enemy" only (see Q13). | **Settled** (2026-12-09) | 09 |
| Q16 | The first HUD frames gave the Minimap a hard edge; the Minimap spec fades it out at Map reach. | Keep the fade. | **Settled** (2026-12-09) | 09 |
| Q17 | The frames draw both maps with the current room lighter. Today only the overlay has two strengths, and the Minimap has one. | Follow the frames on both maps. | **Settled** (2026-12-09) | 09 |
| Q18 | The first HUD frames tilted the Minimap 3°. Rule 4 of the Minimap spec says up on the map is up on the screen. | The Minimap's Dungeon stays upright. Only its place and size follow the frames. | **Settled** (2026-12-09) | 09 |
| Q19 | The controller's map button: the frame says Back (Select); today `toggle_map` is on L3, an open stand-in. | Follow the frame. `toggle_map` moves to the controller's Back button, which frees L3 and settles the Minimap spec's open L3-and-Console question. | **Settled** (2026-12-09) | 04, 09 |
| Q20 | The Button badges in the frame were guesses, except A on the main slot. | Read them from the input map, never written by hand. Today's bindings (A, X, Y, B, RB in fan order) match the frame. | **Settled** (2026-12-09) | 03 |
| Q21 | The Console button is a debug tool, absent from the designs. | It already shows only in debug builds (`Console._enabled`), so nothing changes. It takes whatever the new Theme gives a plain `Button`, and no step styles it further. | **Settled** (2026-12-09) | 01 |
| Q22 | How are the wobble and the hatching made? See "The pencil technique: options". | A, a shader written as code, picked by the developer. Step 01 builds C, and step 02 adds A. | **Settled** (2026-12-09) | — |
| Q23 | Fonts: the frames use Bowlby One and Lilita One beside Fredoka. | Both, as drawn: Bowlby One and Lilita One (Google Fonts, OFL) in `assets/fonts/bowlby-one/` and `assets/fonts/lilita-one/`, with their licences. The step 01 session downloads them. | **Settled** (2026-12-09) | 01 |
| Q24 | Where does a Skill's colour live? | In the Theme, as the other colours do: a `SkillColour` type with three colours per Skill named by the Skill's scene (`attack`, `attack_light`, `attack_dark`, …), and Indigo as the fallback for a Skill without one. | **Settled** (2026-12-09) | 03 |
| Q25 | The design guide says a Skill's colour colours "its Drops". A Drop is a Support, which fits any Skill its filter matches, so it has no one Skill. | Every Drop's token is white, with its Ink line, until Supports belong to Skills. | **Settled** (2026-12-09) | 10 |
| Q26 | When is a slot Held? | While a finger or its controller button holds it. A quick tap shows Held for at least 0.15 s, today's `PRESS_TIME`. | **Settled** (2026-12-09) | 03 |
| Q27 | How long does "just came off cooldown" last? | 0.3 s, today's `FLASH_TIME`, to be tried on the iPhone. | **Settled** (2026-12-09) | 03 |
| Q28 | What does the cooldown wedge show? | The share of the Cooldown done, growing clockwise from 12 o'clock until the face is full as the Skill comes ready, on a face dark for the whole Cooldown. Changed in the refinement round: the first rule, the share left, made a fresh Cooldown look almost ready on the iPhone. | **Open**: changed in the refinement round (2026-12-09), awaiting the developer's confirmation | 03 |
| Q29 | The main slot becomes a diamond 108 square (153 corner to corner), from today's 136 disc. | Follow the frame. The touch area stays a circle of the old 136 across. | **Settled** (2026-12-09) | 03 |
| Q30 | The unavailable state (a Skill that can't be activated for a reason other than its Cooldown, such as a Health cost) is not drawn. | Still out of scope, as in the design system spec. | Open | — |
| Q31 | The Skill bar view as drawn always has its drawer open for one slot. Today the drawer opens on choosing a slot and closes on picking. | The view opens with the main slot chosen and its drawer open. Picking a tile keeps the drawer open, and Back returns to the pause menu in one step. | **Settled** (2026-12-09) | 07 |
| Q32 | The first Skill bar frame labelled the small slots "SLOT 1" to "SLOT 4". The glossary numbers them Slot 2 to Slot 5. | The glossary's: "MAIN", "SLOT 2" … "SLOT 5". | **Settled** (2026-12-09) | 07 |
| Q33 | Each Skill tile's second line read "4 modifiers" or "None yet" in the first frame: placeholder text with no rule behind it. | The Skill's Skill level ("Skill level 2"), since a count of Supports means nothing to the slot being filled. The Empty tile has none. | **Settled** (2026-12-09) | 07 |
| Q34 | The tile of the Skill in the slot is drawn white with "IN SLOT". | Follow the frame. The amber "selected" ring of the old look is gone. | **Settled** (2026-12-09) | 07 |
| Q35 | Which Skill does the page button open, and what does it show from the Empty tile? | The Skill of the tile that has focus, shown or hidden; after a tap, that is the tile just tapped. On the Empty tile it is hidden, and Y does nothing. Its second line is the same as the tile's (Q33). | **Settled** (2026-12-09) | 07 |
| Q36 | The first Skill page frame left out Sockets, Forks, Branches, the Collection and lowering a Skill level, and listed Supports per Skill. | Redraw it with the real content. Done on 2026-12-09: the Skill page section now follows the redrawn frame. What it leaves open is Q48 to Q52. The list of Skills and Previous and Next (LB and RB) go, by the developer's note on the board. | **Settled** (2026-12-09) | 08 |
| Q37 | The first Skill page frame had a description. No Skill has one; it would be text the developer writes. | No description until the developer writes one; the card has no empty space for it. | **Settled** (2026-12-09) | 08 |
| Q38 | Health bars over Enemies: the frame shows no lost chunk and no blink. | Keep both, in the new colours: the lost chunk white, the blink under 25%. | **Settled** (2026-12-09) | 05 |
| Q39 | Keyboard and mouse: hints and badges are for controllers only. | Keyboard and mouse count as touch: no badges, no hints, and the buttons show for the mouse. A key press doesn't change the device. | **Settled** (2026-12-09) | 01 |
| Q40 | Where does "the device in use" live? Autoloads are reserved for `Settings` and `Console`. | A node, `InputDevice`, under `HUD` in `scenes/game.tscn`. It emits `changed(device)`, and the game scene hands it to the screens that need it, as it hands them the player. | **Settled** (2026-12-09) | 01 |
| Q41 | The Map button today shows from the first touch of a launch. | It shows whenever touch is in use, by rule 10, and the first-touch rule goes. | **Settled** (2026-12-09) | 04 |
| Q42 | Tilted pieces: does a tilt tilt what a finger can press? | No. Tilt is drawn only. Hit areas and focus neighbours stay upright. | **Settled** (2026-12-09) | 01 |
| Q43 | Each menu frame has a slightly different ground (stripes at 118° or 135°, 28 to 46 wide). | One Ground for every menu screen: 135°, 36 wide, `#2B2548` and `#2F2950`. The Map keeps its own grid ground. | **Settled** (2026-12-09) | 01 |
| Q44 | Two Drops near each other: the first fight frame put one title above and one below. Since step 10 the second Drop's title covered the first Drop's token. | Each title stays above its own Drop, and shows only where it covers no other Drop's token or title. Taking the Drops nearest the Character first, a title shows unless it would cover another Drop's token or a title already shown; a Drop without its title shows its token alone. A nearer Drop can lose its title to a farther one's token. | **Awaiting the developer's confirmation** (2026-12-09; was settled as "each title stays above its Drop, revisit if they overlap") | 10 |
| Q45 | Text outlines: titles carry an Ink outline and a white Cut edge outside it. A `Label` draws one outline. | Use `LabelSettings` stacked outlines if Godot 4.7 has them (check in step 01). Otherwise a second `Label` behind, drawn only for screen titles. | **Settled** (2026-12-09) | 01 |
| Q46 | Icons the frames draw for themselves: the Resume play triangle, the Map button's map, the Skill page's − and +, and its lock. | Kenney icons only: the Mobile Controls pack's play, minus, plus and lock icons where it has them, or the developer picks. `ui/icon_map.svg` stays for the Map button. Where no icon fits, words: "Changes wait until you leave the Dungeon" needs no lock. | **Settled** (2026-12-09) | 06, 08 |
| Q47 | The Skill page draws Support tokens in a Skill's colour (Fireball orange on "Projectiles pierce an Enemy"), while the HUD's Drops are white (Q25). | Every Support token is white, on the Skill page and on the ground alike, as Q25 says. The Empty tile's token is dashed. | **Settled** (2026-12-09) | 08, 10 |
| Q48 | "Chosen" on the Skill page is a Tile face, a white Cut edge and a white tick badge: a stand-in the designer drew. Today it is an amber border inside the tile. | Take the frame's mark: the white edge and tick. It is apart from focus (yellow), and the white face already means "in the slot" on the Skill bar view. | **Settled** (2026-12-09) | 08 |
| Q49 | The Collection tiles carry tag pills ("NOTHING", "FITS", "NOT MELEE", "NOT MOVEMENT", "ON ATTACK"), stand-ins with no rule. Today the reading ("…: on Teleport, not Spell") shows only on the read-out line. | No tag pills on Collection tiles: a tile shows its token and title, faded when it can't be chosen, and the read-out line says why, as today. Socket tiles keep their "SOCKET 1" tag. | **Settled** (2026-12-09) | 08 |
| Q50 | With no Socket chosen, what fills the Collection column? The frame shows only a Socket chosen. | Today's: the heading "Collection" and the Supports the player owns that sit in no Socket, unfaded, without an Empty tile; choosing one does nothing until a Socket is chosen. | **Settled** (2026-12-09) | 08 |
| Q51 | The page's Skill level and Points: today one line reads "Skill level 2. Points left: 2" over the Character level line, and the tests read it. The frame splits them into the − / + block and the Points pill, and drops the Character level line. | Follow the frame. The Character level line goes from the page (the pause menu shows it); the tests read the Skill level and the points from the new pieces. | **Settled** (2026-12-09) | 08 |
| Q52 | Inside a Dungeon the frame shows the lock on the read-out line while − still looks pressable. | As today: every control stays pressable, and a refused change says why on the read-out line. − and + fade only for their own reasons (Skill level 1, no points left, the highest Skill level). | **Settled** (2026-12-09) | 08 |

## Build steps

Each step is one branch off `master` and one PR, small enough to read in full. Each ends with `tools/check.sh` passing, `/code-review`, the screenshots of what changed and a hand check on the iPhone. Each step brings its own `GLOSSARY.md` rewording (see "Glossary") and its part of `docs/agents/godot-conventions.md` ("Input and UI").

| Step | What | Files | Done when | Blocked by |
|---|---|---|---|---|
| **01 Theme foundation** | The one Theme with flat Stickers (option C), the fonts, the colour roles and type variations this spec lists, the Sticker and hatching pieces, focus, Back, the Controller hint row, the Button badge and `InputDevice`. Today's screens keep working on it. | New `ui/theme/sticker.tres`, `ui/sticker.tscn` and `.gd`, `ui/controller_hints.tscn` and `.gd`, `ui/input_device.gd`; `project.godot` (`gui/theme/custom`); `assets/fonts/bowlby-one/`, `assets/fonts/lilita-one/`; delete `ui/theme/paper.tres`; every `.tscn` under `ui/` that names a variation paper.tres had (variation names kept where they still fit); `scenes/game.tscn` (`InputDevice`); `tests/test_ui_theme.gd`, new `tests/test_input_device.gd`; `docs/agents/godot-conventions.md`. | Every screen draws in the new colours and type, flat. The device swaps on the right inputs. Nothing still loads `paper.tres`. | Nothing open: Q21, Q23, Q39, Q40, Q42, Q43 and Q45 are settled. |
| **02 Pencil** | The wobble and hatching on the Sticker, by option A: a shader written as code. | `ui/sticker.gd` and `.tscn`; new `ui/theme/pencil.gdshader`. | Every Sticker wobbles and is hatched as the frames show, text stays crisp, and frames hold on the iPhone. | 01 (PR #56) |
| **03 Skill slot** | The diamond and discs, the five states, the coloured wedge, Skill colours and Button badges. | `ui/skill_slot_button.gd` and `.tscn`, `ui/sticker.gd` and the pencil shader (the wedge), `ui/skill_bar_hud.gd` and `.tscn` (main slot size, badges), `tests/test_skill_slot_button.gd`, `tests/test_skill_bar_hud.gd`. | The HUD's slots match the touch and controller frames in every state. | 01, Q20, Q24, Q26, Q27, Q28, Q29 |
| **04 HUD top row** | The status group (Level badge, Health, Experience bar), the Pause button on its own, the Map button and Minimap places, and the START and BACK hints on a controller. | New `ui/status_hud.tscn` and `.gd`; `ui/pause_menu.tscn` and `.gd` (the corner button becomes the HUD's Pause button only); `ui/map_hud.tscn` and `.gd` (button and Minimap places, the device rule); `scenes/game.tscn`; `project.godot` (`toggle_map` on Back); new `tests/test_status_hud.gd`, `tests/test_map_hud.gd`. | The HUD matches the touch, fight and controller frames, apart from the slots (03) and the Minimap's drawing (09). | 01, Q1 to Q7, Q19, Q41 |
| **05 Health bars over Enemies** | The small upright Red bar, and no bar over the player. | `characters/health_bar/health_bar.gdshader`, `health_bar.gd` and `.tscn`; `characters/player/player.tscn`; `tests/test_health_bar.gd` if the rules change. | Enemies' bars match the fight frame; the player's Character shows none. | Q1, Q38 |
| **06 Pause menu** | The full-screen Pause menu. | `ui/pause_menu.tscn` and `.gd`, `tests/test_pause_menu.gd`. | It matches the frame, with Resume, Skill bar and a Map tile that opens today's Map overlay until step 09. | 01, 04, Q6 to Q11, Q46 |
| **07 Skill bar view and Skill drawer** | The full-screen tray and drawer, the new Skill tile and the page button. | New `ui/skill_bar_view.tscn` and `.gd`; `ui/skill_tile.gd` and `.tscn`; `ui/pause_menu.gd` and `.tscn`; `ui/skill_bar_hud.gd` and `ui/skill_slot_button.gd` (editing removed); tests for each. | It matches the frame, and every rule of the Skill HUD spec's view still holds or is changed by Q31 to Q35. | 03, 06, Q31 to Q35 |
| **08 Skill page** | The Skill page in the new look, from the redrawn frame. | `ui/skill_page.tscn` and `.gd`, `ui/skill_page_tile.tscn`, delete `ui/theme/clean.tres`; `ui/pause_menu.gd`; `tests/test_skill_page.gd`; `docs/agents/godot-conventions.md` (no second Theme). | It matches the redrawn frame, does all it does today, and nothing loads `clean.tres`. | 07, Q37, Q46 to Q52 |
| **09 Map and Minimap** | The Map screen (or overlay, by Q12) and the Minimap in the new look. | `ui/map_hud.tscn` and `.gd`, `ui/map_view.gd` and `.tscn`, `ui/map_fade.gdshader`, `ui/pause_menu.gd` (the Map tile), `tests/test_map_hud.gd`. | Both maps match the frames as settled, and every rule of the Minimap spec still holds or is changed by Q12 to Q19. | 04, 06, Q11 to Q19 |
| **10 Drops** | The Drop's token, shadow and title pill. | `props/drop.tscn` and `drop.gd`. | Drops match the fight frame. | 01, Q25, Q44, Q47 |

**The order:** 01 first. Then 02, 03, 04, 05 and 10 can run side by side: they touch different files. After 04: 06, then 07, then 08. 09 comes after 06, and one at a time with 07 and 08, since all three change `ui/pause_menu.gd`.

**The Theme is shared.** 01 puts every colour, font size and variation this spec names into `sticker.tres`, so later steps rarely edit it. A later step that must edit it is merged after any other open step that edits it, and rebased on it.

## Glossary

Added to `GLOSSARY.md` with this spec: **Sticker**, **Hatching**, **Skill colour**, **Level badge**, **Experience bar**, **Menu screen**, **Controller hint**, **Button badge**.

To reword when their step lands, once the open questions settle them (not changed now):

- **Cut edge**: no longer said to match a Standee's thick border; a Sticker's 3-unit white edge outside its Ink line (01).
- **System button**: "quieter than a Skill slot" becomes Indigo and square (01).
- **Health bar**: over an Enemy's Standee only; the player's Health shows in the HUD (Q1; 04, 05).
- **Skill tile**: a rectangle with the Skill's colour disc, no longer a hexagon (07).
- **Skill bar view**: a Menu screen with the Skill bar in a row, no longer over the dimmed game; the Skill drawer always open (Q31; 07).
- **Skill drawer**: under the slots, holding the page button (07).
- **Map overlay**: becomes the Map, a Menu screen, if Q12 holds; `toggle_map`'s controller button (Q19; 09).
- **Minimap**: its place on a controller (04, 09).

## Out of scope

- Any change to what a screen does beyond what the open questions settle: Skill rules, Cooldowns, Aim, Drops, Experience.
- The Touch stick's look: no frame draws it.
- "?" markers on the Map (Q13), a description per Skill (Q37), the unavailable slot state (Q30).
- Sound, animation beyond the slot states and the Health bar's lost chunk, screen transitions.
- New screens the frames don't show: settings, a level-up notice, a game over.
