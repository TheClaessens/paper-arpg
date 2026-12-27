# Briar Post UI implementation

This branch implements the six steps of the [approved design](spec.md) together in the game. The study is a visual reference. The game still owns character progression, the Satchel, the Skill bar, input, travel and Saves.

## How to read the changes

1. [PostPaper](../../ui/post_paper.gd) draws the garden, paper, stitching, seals and level strip. [Sticker](../../ui/theme/sticker.tres) supplies button faces, focus and text styles. The headings use the existing Lilita One face and the body uses the game’s rounded type. [SkillFan](../../ui/skill_fan.gd) computes five centres from the safe rectangle and separately reserves room for Pick-up and Undo.
2. [Combat](../../ui/skill_bar_hud.gd) passes those centres to the existing slot controls. Attack gets a wax seal in the main slot. The [folded map](../../ui/map_hud.gd) owns its touch and ignores the duplicate emulated click. Changing Level clears pending combat and Pause touches. A normal pause still distinguishes a continuous hold from a lift.
3. [Pause](../../ui/pause_menu.gd) owns the navigation stack. A courtyard subject and its caption share a button. [CharacterCard](../../ui/character_card.gd) draws the worn prints over the seated fox and extends the canopy and paving on tablets. More owns sound, music, Tips, Seed and the current departure. See the [print inventory](../../standin_art/README.md).
4. [Gear](../../ui/gear_screen.gd) keeps the worn fox and mixed grid beside a scrolling comparison. Only the fixed action commits a change. The selected piece and the held or loose Stamp keep their identity when the Satchel refreshes. The confirmation protects against a second tap.
5. [Skills](../../ui/skill_bar_view.gd) keeps the selection and a visit’s Undo stack. The [drawer](../../ui/skill_drawer.gd) recycles rows and retains the selected row even off screen. Empty is last. Tap it, then a destination. The fan shows full icons during assignment while the combat Cooldown stays intact. [MenuTap](../../ui/menu_tap.gd) rejects a release after dragging, interruption or a change of input.
6. [SkillPage](../../ui/skill_page.gd) keeps the authored coordinates. The map pans independently of the paper. [Skill.refund](../../skills/skill.gd) tries the removal on copied ranks, follows lost Connections and checks Supports against the resulting tags. Take back recalculates through Build. The total stays by the action and long consequences can be read in the scroll. The same [Preview](../../ui/preview.gd) plays the seven Skill and 25 Node recordings. A new selection restarts, a redraw preserves the frame, and hiding releases the stream. See the [five new recording plans](filming.md).

## Verification

- Godot 4.7.2. Run `tools/check.sh` for import, load, comment checks and the GUT suite. The suite includes real recorded video playback, 70 Skills, repeated Undo, duplicate rolls, Stamp identity, controller navigation, synthetic gestures, interrupted actions, alternative paths to Bunch and Support refunds.
- Reviewed live game captures at 568 × 320, 1420 × 800, 1560 × 720 and 1024 × 768 with both world resolution settings. A separate wide-phone run injected unequal safe insets into the capture process only. Tests and captures used temporary profiles.
- Hardware checks remain for two-thumb reach, the home indicator, physical controller focus, reduced motion and sustained playback on a phone. Desktop captures logged renderer and resource cleanup diagnostics after the frames were saved. The automated suite does not establish a clean shutdown on devices.
- The seated fox uses the current equipment artwork fitted to one pose. Check the cap at the ear, the paw at the mug and the mechanical Back against purpose-drawn seated attachments before final art sign-off.

## Follow-up after the in-game review

- [AimMarker](../../characters/player/aim_marker.gd) points the notch at the landing spot returned by the Skill. The [paper ring](../../characters/player/aim_spot.gdshader) stays on the ground behind obstacles. Returning to the starting slot draws a cross beside the fox for either kind of Aim. This leaves the Map arrow and the Loot card clear. The existing input code decides whether lifting cancels.
- [Gear](../../ui/gear_screen.gd) watches the name’s bottom edge. When it leaves the scroll, a strip above the action shows the same rolled name and Rarity mark. The strip takes space from the scroll so the last Stat stays readable. The fox, grid and action keep their places.
- [SkillPage](../../ui/skill_page.gd) uses one refund calculation for the text and the [torn Rank tabs](../../ui/skill_node_button.gd). It moves the tree just enough to include the affected Nodes when they fit. Try Nimble paws as the only way to Bunch, then invest in Sharper carrots. The second path stays gold and Bunch keeps its Rank when taking back Nimble paws.

Reviewed the changes in Godot at 568 × 320, 1440 × 810, 1560 × 720 with unequal insets and 1024 × 768. These runs used scripted controls on desktop. For the next objective, start a fresh session with this note and the [spec](spec.md). Check the torn corner at phone size and the cancel mark while steering with a second thumb on hardware.

## Final review

- [Game](../../scenes/game.gd) drops the current movement, Map, Pause, Pick-up and Skill touches on death and travel. The Touch stick claims the rest of its finger’s motion and lift even over another control. The Map uses the same swipe limit for a mouse and a finger.
- Returning from the Console cancels pending presses. Learn uses the same drag check as Skills before placing a Skill. If the Preview fails, its Learn card shows the Skill picture.
- The [drawer](../../ui/skill_drawer.gd) reserves a separate 72-unit strip for fast scrolling. The first visit still completes the saved Skill bar Tip. On that visit its arrows can guide an unslotted Skill to a vacant slot until the bar changes. They never suggest replacing an occupied slot.
- The [Skill tree](../../ui/skill_page.gd) waits for the lift before moving a tapped Node. The tighter Travel node labels leave room for the next ring. Long Skill descriptions also scroll with the controller shoulders.
- The [Theme](../../ui/theme/sticker.tres) owns the paper colours. The courtyard draws the unseen Gear count above its ticket and redraws the scarf, bag and seat in front of the tail. Compare the natural tail and the clockwork Back on return from Gear.
