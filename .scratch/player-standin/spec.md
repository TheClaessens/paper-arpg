# Player Standee

Replace the player's art only. The approved illustrated walk and cast are temporary AI-generated art under
`standin_art/hero/`, alongside the existing exception for stand-in icons. Keep the Kenney frames available.
No new glossary terms.

- The Standee uses individual transparent 96 × 128 poses, with the boots at the bottom. Keep the Cut edge,
  Blob shadow, hit feedback, Facing and mirroring. Turn off walk wobble for the player only.
- Hold Anticipation while idle. Loop eight walk poses at 110 ms each. Start on pose 2 so the first weight
  transfer follows the recovery step. Use the same order when starting from rest.
- On successful Fireball activation, plant for 65 ms, then play Anticipation, Lift, Gather, Extend and
  Release for 75, 65, 90, 50 and 120 ms. Return through Extend for 55 ms and step out for 80 ms.
  This replaces the activation stretch for Fireball. Keep the direct 400 ms cast available in the art package.
- The 600 ms animation only changes the picture. Keep movement, Facing, Cooldowns and immediate Skill effects.
  A ball may already be in flight when the hand opens. Hitstop and pause freeze playback.
- A successful new Fireball restarts the sequence. A failed activation leaves it alone. A movement Skill
  cancels it. Other Skills keep their existing stretch. Death cancels it and sinks in idle.
  When the sequence ends, use current velocity to choose idle or walk. Enemies are unchanged.
- Verify timing, pose dimensions, transitions and interruptions in GUT, run tools/check.sh and capture in-game
  views. The standalone preview remains a reference for the art and timing.
