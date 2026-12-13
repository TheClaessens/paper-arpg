# Player Standee

Replace the player’s art and time Fireball to the hand opening. The approved illustrated walk and cast are temporary AI-generated art under
`standin_art/hero/`, alongside the existing exception for stand-in icons. Keep the Kenney frames available.
No new glossary terms.

- The Standee uses individual transparent 96 × 128 poses, with the boots at the bottom. Keep the Cut edge,
  Blob shadow, hit feedback, Facing and mirroring. Turn off walk wobble for the player only.
- Hold Anticipation while idle. Loop eight walk poses at 110 ms each. Start on pose 2 so the first weight
  transfer follows the recovery step. Use the same order when starting from rest.
- Fireball from the Skill bar plants the player for 250 ms. Play Plant, Anticipation, Lift, Gather
  and Extend for 25, 30, 30, 40 and 25 ms. Launch all balls once when Release begins at 150 ms.
  Show Release for 50 ms, retract through Extend for 20 ms, then step out for 30 ms.
- On successful activation, fix the Aim and Facing, take the Snapshot, pay Health, start the Cooldown
  and apply activation Triggers as usual. Hold velocity at zero and refuse further Skill requests until
  the full animation ends. Do not buffer taps. A held input can resume on the first free physics step.
- Run the poses and release on physics time. Hitstop and pause freeze them. Death and Level changes
  cancel the sequence and discard any unreleased balls without refund. A failed activation never locks
  movement. Keep Attack, Enemies and direct Skill tests independent of the player's animation.
- Verify pose dimensions, release and recovery timing, interruption, movement, Aim and input in GUT.
  Run tools/check.sh and capture in-game views. The original art preview shows the earlier slower study.
