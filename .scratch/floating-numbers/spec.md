# Floating numbers

Status: done. The developer missed seeing Damage on the screen, and picked the look on 24 December 2026 from three
filmed in the game: ink lettering, paper scraps and cut-out paper digits. They picked the ink lettering.

## Settled by the developer

- **Look:** the game's Lilita One in cream with a thick brown ink line. No picture is needed.
- Shown with the look, with no objection: a Super carrot's Hit is bigger and gold, Damage the player takes is red,
  healing is green with a plus, and Hits that follow each other quickly on one Character add up.

## Claude's choices

- "Quickly" is 0.3 s after the last one. The number then pops again, over where the Character is now.
- A Hit's number is the whole Hit, also when less Health was left. Healing's is what was really gained, so at full
  Health there is none.
- A Hit with no Damage, a Health cost, and an Ally show none. Ally Health drains by itself, and the crowd is busy enough.
- A number never lies over another: it takes the nearest free place on the screen, up or to the side.
- It lives beside the Character, so a kill's number stays, and it runs through the hitstop. All sizes and times are
  placeholders.

## How it fits the code

- `FloatingNumbers` is a component of the player and the Enemies. It listens to the Hurtbox's `hit_taken` and to
  Health's new `healed`, and makes a `FloatingNumber`, the label that plays and frees itself.
- `HitFeedback.big_number` makes a Hit's number stand out: `super_hit_feedback.tres` sets it.
