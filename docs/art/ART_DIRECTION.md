# Briar Post • Art direction

**Can you find the fox, count the hares and follow the letter to its target?**
Try it with the picture at phone size. Then find the stairs. These are the first
checks for a new Enemy, a change to the garden or a busier HUD.

![Godot capture with the fox, three hares, Fireball, the stairs and touch controls](references/courtyard.png)

*Godot, Briar Post at `87707a3`.* Use this frame to judge scale, contrast and the
space the controls occupy. Use the original illustration below for the brushwork,
silhouettes and layers of paper.

![Selected Briar Post study of the fox throwing a letter in a ruined garden](references/briar-post-detail.png)

*Original concept study.* The fox's sweep of blue and orange survives the move
into the game. The smaller hares still have a broken line of ears above the Pack.
The postbox draws the eye to the Exit without putting a red shape in the flight path.

## Choose a starting point

| Work | First reference | What to return |
| --- | --- | --- |
| [Characters](characters.md) | [Pose study](references/briar-post-poses.png) and [hare print](../../standin_art/briar/characters/hare.png) | A [brief](templates/enemy.md) and a lineup beside the fox and hare |
| [Environments](environments.md) | [Folded scenery](references/coast/folds.webp) for depth and [garden](references/courtyard.png) for play | A [region brief](templates/region.md) and a [landmark](folded-card.md) at game scale |
| [Effects](effects.md) | [Aim](references/aim.png), [release](references/cast.png) and [Hit](references/impact.png) | The same event at the same time in both builds |
| [Interface](interface.md) | [Pause menu](references/pause.png) and [Skill page](references/fireball.png) | A comparison with touch and controller controls, including focus and Cooldown |

[Production and review](production.md) explains how to reproduce a shot, judge a
revision and hand off the work. In Codex, invoke
[`$paper-art-director`](../../.agents/skills/paper-art-director/SKILL.md) with the
subject, the stage you want and any choices you have already made.

## What holds the world together

- **One physical scale.** The camera looks down at a tabletop. Each Standee is a
  rigid print seated in a slotted foot. The whole piece tips, the face changes
  in one step and the Blob shadow stays on the ground. Fold the scenery around
  the Standees. Give substantial forms a footprint, sides and a top that
  catches the light. Leave room around the playable area.
- **Shape before surface.** Start with broad gouache shapes. Keep dark ink narrow
  and grain fine. Remove the stitches, leaf veins and envelope emblems in your
  mind. The pose, route and action should still be clear.
- **Colour has a job.** The fox owns the strongest pairing of russet and royal
  blue. Navy and plum feet distinguish the two sides. Reserve bright moving
  accents for Skills. Keep saturated flowers near the perimeter.
- **Room for play.** A continuous, quieter surface runs under the action.
  Tall scenery belongs behind it. The HUD uses the same printed material and
  gives numbers and Controller hints steady, high-contrast places to sit.

Keep the camera, physical construction, visual hierarchy and postal motifs
recognisable across regions. Local colour, light, ground material, plant shapes
and architecture can change. Decide what to vary before producing a batch.

## Authority and provenance

The [original brief](../../.scratch/briar-post/spec.md) records the selected idea.
[ADR 0005](../adr/0005-briar-post.md) explains which earlier rendering decisions
changed. The [glossary](../../GLOSSARY.md) names the pieces in play.
The [art inventory](../../standin_art/README.md) records which parts are temporary
and how they were made. The [README](../../README.MD) limits the generated-art
exception to the experiment. Keep later production decisions explicit.
