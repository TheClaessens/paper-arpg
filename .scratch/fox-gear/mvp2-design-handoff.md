# Fox Gear MVP 2 · Pockets design pass

Continue the mobile landscape UI design with Thomas. Start by trying the [current offline study](file:///Users/thomasclaessens/.codex/visualizations/2026/12/19/01a28d30-b91d-77a1-8296-da9eef7aab82/Pockets-v2/Pockets.html) at 568 × 320 and 667 × 375, with touch and no hover. Get his reaction to the two screens before settling rules or writing a spec. No Godot implementation is requested.

## What Thomas decided

- The expandable postal-tag pause menu is approved **as a concept**. The first pass had Gear, Skill bar, Map, More and a separate Resume. Preserve this direction.
- Pockets is the preferred direction for Gear. Tap the fox's Headwear, casting paw or Back to browse replacements. There is **one global limit** across all Gear. Thomas suggested 30 as a working number. There are no separate pocket limits or town allocations.
- Thomas wants inventory management and friction, a mobile-first game UI, and both layout and visual finish improved. Neither of the revised screens has been approved. The earlier 8 × 5 packing exercise and the delivery envelope are historical alternatives.
- This is a design study. The numbers, names, recolours, extra flower trims and stat effects are illustrative. In the actual MVP 1, Gear changes Appearance only. The natural paw and tail belong to the fox. See [the spec](spec.md) and [glossary](../../GLOSSARY.md).

## Try it

1. Open Gear from the pause menu. The fox stays in the same courtyard. The right side switches from postal tags to the selected area's collection. Only the Gear route works. Skill bar, Map, More and Resume are visual placeholders.
2. Compare the Postal cap with the Airmail hat. Fire Damage goes from 4% to 12% while Max Health goes from 12 to 4. Tap a different piece to compare it. Swipe the collection vertically or tap its range to change pages. Eight visible pieces is a page size.
3. Equip a hat. The previous hat occupies its place. The confirmation stamp holds the result, so tapping twice cannot remove it. Tap the lower left On fox tag to inspect removal. Select a replacement using a pin or by tapping the corresponding part of the fox.
4. Try replacing a natural part, then restoring it. Go Back to see the same Appearance in the pause menu. Reloading resets everything.
5. Append `#full` or `#hats` to the file URL **and reload**. The first starts with mixed Gear at 30/30. The second puts all 30 in Headwear and leaves the other areas empty. Only spare Gear counts in this sketch. Swapping two pieces works at capacity. Removing a piece needs one free space. Equipping over a natural part frees a space. These are proposals.

## Where to focus next

Ask Thomas for his reaction first. My next test would be whether a player can find the best Health hat across multiple pages. Only Fire Damage is marked in the collection, the comparison shows two stats, and all other information requires selecting a piece. The earlier list made side-by-side comparisons easier but showed only three alternatives. Test whether the On fox removal action and page control are discoverable without prompting. Repeated art is temporary.

The big unresolved design question is what happens when the **next pickup** arrives at 30/30. There is no pickup, discard, storage, economy or return-to-town flow in this study. Explore what to keep or leave behind before adding inventory rules. No decision yet on the exact cap, equipped pieces counting, tie-breaking or sorting, stat scaling, controller focus or deeper More navigation.

## Files and verification

Current editable folder on this Mac

`/Users/thomasclaessens/.codex/visualizations/2026/12/19/01a28d30-b91d-77a1-8296-da9eef7aab82/Pockets-v2`

- `Pockets.html` is standalone. [Pause](file:///Users/thomasclaessens/.codex/visualizations/2026/12/19/01a28d30-b91d-77a1-8296-da9eef7aab82/Pockets-v2/Pause.png) and [Gear](file:///Users/thomasclaessens/.codex/visualizations/2026/12/19/01a28d30-b91d-77a1-8296-da9eef7aab82/Pockets-v2/Gear.png) are full-resolution captures. Other states include Equipped, Bare, Full, Page2, Back, Empty and Changed. Files ending in -568 or -667 show actual viewport sizes.
- Edit `draw.js` and rebuild in that folder with `node build.cjs`. It embeds temporary art from standin_art/fox_gear and standin_art/briar/garden, plus project fonts. Preserve this revision when iterating. Ignore one-off transformation scripts fix.cjs, update.cjs and polish.cjs.
- `node check.cjs` uses headless Chrome with the local cached Playwright path in its first line. It rewrites captures. Touch emulation passed at both sizes for navigation, swapping, double taps, removal, restoring a bare head, changing a paw and tail, full-bag handling, empty categories and swiping through four pages. No physical phone, controller or performance verification. The study redraws a large canvas and uses broad hit regions. Do not port this drawing code into Godot.
- The [first concept viewer](file:///Users/thomasclaessens/.codex/visualizations/2026/12/19/01a28d30-b91d-77a1-8296-da9eef7aab82/Fox-Gear.html) and [older review brief](mvp2-handoff.md) explain the exploration. Earlier references included [Diablo Immortal's upgrade indicator](https://hellhades.com/diablo-immortal-dont-make-this-gearing-mistake/), [console Diablo III Quick Equip](https://diablo.blizzplanet.com/blog/comments/sony-playstation-3-conversations-with-the-diablo-iii-creators-video) and [Monster Hunter Rise's menu](https://game.capcom.com/manual/MHRISE/en/switch/page/4/2).

Read AGENTS.md before continuing. There was extensive unrelated staged and unstaged work on claude/trim-fat. Leave it intact. This handoff is the only repository addition from this pass. No branch, commit, MVP 2 spec or gameplay changes.
