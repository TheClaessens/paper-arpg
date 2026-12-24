# Effects • Follow the letter

[Art direction](ART_DIRECTION.md) · [Capture recipe](production.md)

![Aiming with the printed fox leaning back beside a striped line](references/aim.png)

**Aim.** A drag turns the print and draws the striped line. The small gold arrow
at the player's foot still shows Facing. Try aiming opposite to Facing and
cancelling while walking. Both cues need to survive a busy background.

![On release the fox changes pose as the envelope leaves its paw](references/cast.png)

**Release.** The Skill determines when the print changes. A tap skips the gather.
The release stays up for 0.23 seconds. Another activation restarts it. A Hit can
interrupt it. Keep the moving letter separate from the painted hand.

In the [letter artwork](../../standin_art/briar/effects/flaming_letter.svg), the
envelope centre is at x = 245 of 320. On the [0.96 m quad](../../skills/fireball/ball.tscn)
that is 0.255 m right of centre. The negative mesh offset places the envelope
over the collision sphere. Recalculate this offset if the design changes.
The [shader](../../skills/projectile/flying_print.gdshader) keeps the flap upright as
the shot turns. Distance drives the flutter, so pausing freezes the scraps.

![The front hare flashes while the other hares remain legible](references/impact.png)

**Hit.** The struck piece flashes white and tips back. The
[particle scene](../../skills/impact.tscn) emits 13 printed scraps with a
0.26 second lifetime. The neighbouring silhouettes stay readable. Those values
describe the current effect. For another Skill, judge the result at play speed
and check whether the player can still identify the next threat.

These are close-ups of the running game. Review the [whole frame](references/courtyard.png)
before choosing the final size. A larger painting can suggest a longer reach.
Keep visible contact, actual reach and activation time aligned.
