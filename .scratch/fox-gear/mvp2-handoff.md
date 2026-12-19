# Fox Gear MVP 2 · Independent first-use review

Start in a fresh session. Review the current interactive design as a player
before reading the design history or inspecting its source. This is a
read-only review. Leave the game, prototype and working tree unchanged.

## First pass

Open [the latest offline prototype](file:///Users/thomasclaessens/.codex/visualizations/2026/12/18/01a28a82-8800-7e12-a3d9-042e21af10e4/Gear-8x5.html).
If the link does not open, the standalone file on this Mac is

`/Users/thomasclaessens/.codex/visualizations/2026/12/18/01a28a82-8800-7e12-a3d9-042e21af10e4/Gear-8x5.html`

Begin at **568 × 320 landscape** with touch emulation and no hover. Use
667 × 375 for a second pass. Record your first impression before interacting.
What can you tell at a glance? Where would you tap first?

1. Find a hat that improves Fire Damage. Decide what you would give up.
2. Equip it. Find out what changed and where your previous hat went.
3. Rearrange a small item. Start another move, then change your mind.
4. Close and reopen the bag. Check what the fox has equipped.

Record unexpected results, missed taps and anything you had to guess before
reading further. If you have only a mouse, report that limitation. Explicitly
distinguish observed behaviour from expectations about physical phones.

---

## Context for the second pass

The goal is to quickly understand what you carry, compare stats and swap
Gear on a small phone. The developer chose an **8 × 5** bag after comparing
it to 6 × 4. Items cannot rotate. The proposed widths × heights are 1 × 3
for tails, 1 × 1 for paws and 2 × 2 for hats. Space pressure should eventually
make players prioritise pickups or return to town.

The bag should cover roughly half to three quarters of the screen. Inspection
belongs in a temporary tooltip opened by tap, click or hover. The developer
removed the ground section, Undo, free-space count and filter. The latest
request to remove “Worn” was interpreted as removing the entire equipped
strip. The tooltip still compares the selected piece with its equipped
counterpart. Assess what this means for finding equipped gear, especially
when the bag contains no alternative for that area.

The current prototype is a standalone HTML study over a static gameplay
capture. Gear swaps exchange two pieces of the same shape. Move highlights
valid top-left cells. Reloading resets the study. Names, recolours, stats,
sell values and sample contents are illustrative. No economy, item generation,
town loop or inventory rules have been approved. The fox preview and
peel-and-glue interaction are deferred. The old scrapbook ticket is historical
context, not the current menu brief.

Check whether the hidden stats still support quick scanning, whether the
tooltip obscures other useful targets, and whether the narrow pieces remain
easy to recognise and select. Try a nearly full bag and inspect a piece with
no legal destination. Consider how the player could restore the natural paw
or tail or remove a hat. The study does not implement these MVP 1 choices.

## Evidence and boundaries

- MVP 1 merged in PR #116. See [the spec](spec.md), [the earlier follow-up](issues/01-scrapbook.md)
  and [the glossary](../../GLOSSARY.md). The active menu study supersedes the
  older scrapbook and grid comparison prototypes.
- [Browsing](file:///Users/thomasclaessens/.codex/visualizations/2026/12/18/01a28a82-8800-7e12-a3d9-042e21af10e4/tidy.png)
  and [inspection](file:///Users/thomasclaessens/.codex/visualizations/2026/12/18/01a28a82-8800-7e12-a3d9-042e21af10e4/tidytap.png)
  are fallback captures. The HTML embeds its art and requires no server.
- Scripted browser checks passed at both sizes for tooltip bounds, moving,
  equipping and reopening. These checks do not establish usability. Physical
  touch and controller use remain untested. The prototype has no controller
  navigation. The game has no MVP 2 implementation or approved MVP 2 spec.
- The checkout was on `claude/trim-fat` with unrelated staged and unstaged
  work. Check live status before doing anything in the repository. Follow
  AGENTS.md. Do not switch branches or stage anything for this review.

## Return to the developer

Give your unprompted first impression, then up to three prioritised findings.
For each, describe the task, the observed friction and the smallest change
worth testing. Include what you would keep, the devices or emulation used,
and any decision that needs the developer. Give your own judgment before
suggesting a redesign. Stop for feedback before a spec or implementation.
