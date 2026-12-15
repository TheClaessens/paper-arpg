# Keeping Briar Post reproducible

The developer accepted the direction of the [Briar Post experiment](../briar-post/spec.md)
and the following three steps for carrying it forward. A fresh session should be able
to work from the checkout alone. Use the existing [glossary](../../GLOSSARY.md).
This agreement adds no gameplay terms or rules.

## 1. Preserve the reference

Finish documenting the current experiment on its branch. Keep an illustrated guide,
the original selected studies, links to the production sheets and their prompts, and
examples of what Godot actually drew. Identify what the illustrator supplies, what
Godot adds and which decisions can change with a new location. Include a correction
that a future reviewer can recognise at play size.

Give an artist a reusable brief for an Enemy and another for a region. Give Codex
a project skill named `paper-art-director` that uses the same sources, respects the
requested stage of work and directs review across a batch. Keep reference media out
of Godot's imports. Preserve the README's scope for temporary generated artwork.

Check that a clean checkout contains the references, the skill can find them and
the game still passes its existing checks. No change to the running game in this step.

## 2. Reproduce the comparisons · skipped

The developer chose to skip the showroom, region viewer and permanent capture
tools while prototyping. Make comparisons on demand with the existing game,
screenshots and play checks. Keep the camera, scale, seed and input fixed
when judging a revision.

## 3. Prove it in a fresh session

Use the guide and skill to take two contrasting Enemies through the process. Compare
them with the fox and hare, individually and together at game scale. Record what the
session had to rediscover and revise the guide accordingly. See the
[two Enemy studies](../briar-post-enemy-study/spec.md).

For a larger cast, compare all silhouettes first, finish the two extremes, then work
in small batches. For a second region, prove one room before deciding which settings
to extract into a Godot resource. Keep the shared camera, materials and movement.
The ten Enemies and coastal setting are examples. Choosing Enemy kinds, changing
what a Pack contains and choosing a new region remain separate design decisions.
