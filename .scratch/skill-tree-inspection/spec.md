# Skill page: inspect Branches on the path

Status: **needs-info**. The developer approved the tree-first direction, contextual Branch detail, preview approach and consequences below. The remaining layout and interaction details must be settled before implementation. Recommendations are identified separately from agreed behaviour.

## Design references

These are two states of the same Branch, not alternative layouts:

- [Searing Line before selection](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9n520tjh6e1r6jpm3ff4e39)
- [Searing Line selected](https://paraframe.app/boards/01m9n4ppaa6krj9wax8w2xj79m?frame=01m9n520v2dcgwkgj9k4hv7y1y)

The frames and clickable prototype are design artifacts, not game art or authoritative content. Their handwritten icons, words and illustration are stand-ins. The README prohibits AI-generated game art and text apart from its stated `standin_art/` exception. Follow the README for shipping content: use existing gameplay assets and developer-provided player-facing wording; do not ship the prototype's assets. The frames show interaction and relative prominence, not an instruction to copy their HTML, art, fonts or colours.

## Agreed interaction

The Skill page opens with no Branch detail open. Its Forks and Branches are the main way to explore the Skill: their spatial relationships and the chosen path remain legible. A Branch can have focus without being chosen.

Tapping a Branch, or activating it on a controller, opens a compact detail anchored beside it. Opening it does not change the Build. It shows the Branch's name and what it does, using numbers, a fixed example with Replay, or both as appropriate to the content. Replay starts an example again and does not change the Build. An example is fixed: it does not reflect the player's current Build, Supports, Synergies or Timed Modifiers.

The detail offers a distinct Select action for an eligible unchosen Branch and Deselect for a chosen Branch. Choosing or deselecting updates the path in place, keeping the player on the Branch and its detail. Tapping another Branch switches the detail to that Branch. Close, tapping outside, or Back dismisses it; controller focus returns to the Branch just inspected. Touch and controller both reach the detail and its actions.

The reference shows Fireball at Skill level 3 with Pierce chosen. Inspecting Searing Line describes and demonstrates a Fireball kill causing a Burst at the killed Enemy, reaching nearby Enemies. Before choosing it the action is Select; after choosing it the path extends from Pierce to Searing Line and the action is Deselect. Lance of Fire is the other Branch of that Fork: it makes Fireball fly twice as fast and twice as far. These examples explain the interaction, not a requirement to make production previews for the present content. The developer supplies player-facing wording and approves the assets under the README.

## Scope and rules that remain

The Skill page supports Fork and Branch topologies generically, including those of every current Skill, not only Fireball or the layout shown in the sketch. A Fork that follows a Branch stays dependent on that Branch; an on-the-line Fork stays independent. Paths that stay apart meet at a later on-the-line Fork or end apart. Preserve every current Fork and Branch, including Fireball's independent Skill level 4 Fork.

The page remains reachable from the Skill drawer's page button. Skill-level changes, points, Sockets, the Support picker, Back and the existing reports and refusal reasons remain available. Current Skill content is AI-generated and serves as illustration and test fixtures. The developer intends to start that content from a clean slate and design Skills one by one while keeping the system. This step removes none of it and does not require production previews or bespoke work for every current Skill. It does not change the underlying Skill, Fork, Branch, Support or Build rules, author new Branch effects, add Support preview UI, or redesign other screens.

A Fork opens at its Skill level, and a Fork following a Branch is offered and open only while that Branch is chosen. A Fork offers one chosen Branch or none. Choosing another Branch in a Fork, or none, lets go of Branches chosen in all Forks that follow it; Supports that no longer fit return to the Collection. Lowering a Skill level also closes Forks above it, lets go of their Branches, returns Supports that no longer fit and refunds the point. Inspecting and previewing alone do none of this. Select or Deselect takes effect immediately, without an advance warning. It recursively clears choices in Forks that are no longer offered; it does not delete the Branches themselves. Choices in independent Forks remain. If the parent Branch is chosen again later, previously cleared choices are not automatically reselected. Preserve the existing after-change feedback for cleared choices and returned Supports.

Inside a Dungeon the existing Build rules refuse Skill-level changes, Branch selection and clearing, and Support socketing and unsocketing. Existing refusal reasons must remain understandable. Skill bar assignment has its existing rules.

## Authoring guideline for previews

The developer decides how to explain each Skill, Branch and potentially Support when authoring its content; this is a design judgment, not a rule inferred automatically from a stat or effect category. Simple stat changes can use numbers alone. A distinctive behaviour can merit a fixed example, with numbers as well where helpful. The same Range change might need only numbers on Fireball, while a shockwave whose extent defines it might merit an example. This guideline does not require demonstrations for every existing fixture. Support preview UI is outside this step.

## Recommendations to confirm

These make the direction concrete but are not yet developer decisions:

- Keep the full tree in place within the safe area while its detail is open. If a Skill's topology cannot fit legibly, decide how to navigate it without obscuring the inspected Branch or losing the chosen path. Place the detail in available space without covering the relevant path or clipping at an edge.
- Let the player inspect a closed or otherwise unavailable Branch, read why its Fork is unavailable and see its action as unavailable. Preserve the existing reason and do not silently change the Build. Decide how an unavailable action responds to touch and controller activation.
- Inside a Dungeon allow inspection and any available preview, but treat the Build as read-only: attempted edits retain the existing explanation. Keep the detail open after a refusal.

The surrounding page composition still needs a design pass at the game's landscape sizes to place Skill level, points, Sockets, Support picker, Back and reports without sacrificing the path. Controller focus movement into and between detail actions, the initial focus, and fitting larger trees also need to be specified in that pass. These recommendations and layout details need developer agreement before code.

## Acceptance

Once the outstanding decisions and recommendations are settled:

1. Every current Skill shows its own existing Fork and Branch relationships, including dependent and independent Forks; the chosen route is distinguishable from focus.
2. The page starts with its detail closed. Touch or controller activation opens it without changing the Build; tapping another Branch switches it, and Close, outside tap or Back dismisses it. Back restores controller focus to the inspected Branch.
3. Select and Deselect are separate from inspection. A successful change updates the chosen route in place, leaves the player at the Branch, and applies the existing Build rules. It takes effect without an advance warning and retains the existing after-change feedback for cleared choices and returned Supports.
4. The detail can present authored numbers, a fixed example with Replay, or both, without automatically inferring the presentation from a stat or effect category. An example does not reflect or mutate the Build. Test this with representative fixtures; production previews for every current Skill are not required.
5. The existing page entry, Skill-level and Support operations, Dungeon restrictions and refusal explanations remain usable on touch and controller, within the landscape safe area.
6. Ship existing gameplay assets and developer-provided player-facing wording, not the AI-generated art or words of the frames or prototype.

## Remaining details — settle before code

- Agree the page composition and the recommendations above, including the treatment of unavailable Branches and Dungeon refusals.
- Decide controller focus movement within the detail and initial focus; define how larger trees fit or move within the safe area, with an artifact where helpful.
- Decide whether a fixed example starts automatically and whether it loops. Work out how the developer supplies and approves each example and its wording under the README.

## Glossary

The existing terms **Skill page**, **Fork**, **Branch**, **Skill level** and **Build** describe this work. The settled change to the Skill page entry records that inspecting a Branch opens its detail; no new game term is needed. The rest of the entry remains subject to the page-composition and navigation decisions above.
