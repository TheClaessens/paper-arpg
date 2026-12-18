# A Console that is easy to read and to use

Status: ready-for-agent

The developer finds the Console hard to read and hard to use. It shows the game's large font in a 280 px box, so about seven wrapped lines fit. `help` writes each name twice and wraps mid-sentence. You type at the top and read at the bottom. Commands, answers and errors share one colour. All 28 commands have to be typed from memory, and on the iPhone every word goes through the on-screen keyboard. The design was settled on the canvas [Console redesign](https://claude.ai/artifact/4F9YdifEeoA2GjFRmYHeff) on 2026-12-18: its first artboard is the clickable prototype and its third shows the iPhone with the keyboard up. The work sits between README steps and is shipped like one.

## Requirements

1. **Look.** The Console has its own Theme (`autoloads/console/console_theme.tres`), so the game's Theme no longer reaches it. It uses a monospace `SystemFont` (Menlo, SF Mono, Consolas, DejaVu Sans Mono, then monospace) at 14 px for input and 13 px for output, so no font is vendored. The panel is near-black (`#111318` at 96 %). Five colours, the prototype's:
   - Text: `#E7E9EE`.
   - Dim (a command you ran, quiet notes): `#8B93A1`.
   - Command names: amber `#F5B94A`.
   - Arguments: blue `#8FB8FF`.
   - The Console's own errors: orange `#FF8F6B`.
2. **Layout.** The `>_` button stays where it is, at the top centre of the SafeArea. The panel opens below it and spans the SafeArea's width, 420 px tall at a 1280×720 viewport. Inside, from left to right:
   - **The command list** is 300 px wide and scrolls. It shows each group's name over that group's commands, as buttons that wrap.
   - **The right side**, from top to bottom: the pinned row, the output, the hint row, and the input row. The input row has the field and a Run button.
3. **Groups.** `register()` takes a group, a usage and a help line: `Console.register(&"tree", _cmd_tree, &"Build", "<skill>", "List a Skill's Nodes, numbered, with their Ranks.")`.
   - The groups and their order are a const in `console.gd`: World, Player, Build, Draw, Settings, Touch, Conversation, Console.
   - Registering under any other group asserts.
   - Within a group, commands are listed by name.
4. **Usage and help.**
   - The usage holds only the arguments, without the command's name. It is empty for a command that takes none.
   - The help is one sentence of at most about 50 characters, without the usage.
   - Every caller's call is rewritten to this form. The help lines are the prototype's.
5. **Usage grammar.** Words are separated by spaces, and `[ ]` marks optional words.
   - `<x>` is a value to type. `<x|a|b>` is a value to type, or one of the literal words `a`, `b`.
   - `<a-b>`, where a and b are whole numbers, is any number from a to b.
   - `a|b|c` outside angle brackets is one of those literal words.
   - The Console uses the grammar for three things: the hint row, the values it suggests, and its check for missing arguments.
6. **Values.** `Console.register_values(&"skill", callback)` names where the values of `<skill>` come from. The callback returns a `PackedStringArray`. It is dropped with its node, as commands are.
   - The Console registers `setting`.
   - The player's Build registers `skill`, its Skills' names.
   - The Player registers `modifier`, the proof Modifiers.
   - The usages that today say `<name>` for a proof Modifier say `<modifier>`: `modifier`, `support`, `socket`.
   - Literal words and number ranges need no callback.
   - `<node>` has no values. `tree <skill>` lists the numbers. A values callback gets no arguments, so it can't depend on the words typed before.
7. **Tapping a command in the list.**
   - A command with an empty usage runs at once.
   - Any other command fills the field with its name and a space, and focuses the field.
8. **Hint row.**
   - While the field's first word starts a command's name, the row shows that command's name in amber, its usage in blue and its help dimmed. With several matches, the first by name.
   - Once a space follows a whole command name, the row also shows a button for each value of the argument being typed whose start matches what is typed (all values while nothing is typed). Tapping one puts it in place of that word, followed by a space.
   - With no match, the row says: "Tap a command, or type one. Tab completes, ↑ ↓ walk the history."
   - While the first word is typed, commands whose name doesn't start with it are dimmed in the list. The command whose whole name is typed is marked.
9. **Keys in the field.**
   - Enter or Run runs the line.
   - Tab completes the command's name, or the argument being typed, to the first match, and adds a space. The Tab never moves focus.
   - ↑ and ↓ walk the lines run since launch. Lines that failed are kept too, so a typo can be fixed. A line run twice in a row is kept once. ↓ past the last line empties the field.
   - The `` ` `` key still toggles the Console and never reaches the field.
10. **Running a line.**
    - The output first gets `› ` and the line, dimmed.
    - An unknown name answers, in orange, `Unknown command 'x'.` and up to three commands ranked by `String.similarity()` above 0.3: `Did you mean 'tree' or 'tp'?`.
    - Fewer words than the usage requires answers `Usage: tree <skill>` in orange, and the command doesn't run.
    - Otherwise the command's reply is shown in the text colour. A command keeps its own checks: the Console only counts words.
    - The output keeps its last 500 lines. Older ones drop off, so a long playtest doesn't slow the label down.
11. **Tables.** `help` and `settings` answer in aligned columns, using the RichTextLabel's `[table]`.
    - `help`: every command's name in amber, its usage in blue, then its help.
    - `settings`: each setting's name in amber, its value in blue, then its description.
12. **`clear`.** A new Console command that empties the output.
13. **Pinned row.** A row of buttons above the output. Each button has a dot, green (`#6BD69B`) when on and grey (`#4A505C`) when off. A tap runs the button's command, so the output names what ran, and then the dot is redrawn.
    - **Toggles.** `Console.register_toggle(command, callback, group, help, state)` registers a command that takes no arguments, and pins it. Its usage is empty. `state` is a Callable that returns whether the toggle is on. It is dropped with its owner, as commands are. The toggles are `collisions` and `nav` (the Console), `aggro` (Aggro, whose state is static, as its callback is), and `immortal` (the Player).
    - **Bool settings.** Each one gets a button whose dot shows its value and that runs `set <setting> <the opposite value>`.
    - **Order.** Toggles come first, in group order and then by name, followed by settings in `DEFINITIONS` order.
    - **Redraw.** Every dot is redrawn whenever the Console opens and after every line it runs, because a typed command may flip a toggle too.
14. **Focus and the iPhone keyboard.**
    - Opening the Console with the `` ` `` key focuses the field, as today.
    - Opening it with the `>_` button or both sticks doesn't. A tap then runs a command or fills the field without raising the keyboard until the field is focused.
    - While the on-screen keyboard is up (`DisplayServer.virtual_keyboard_get_height() > 0`), the command list hides, and the panel ends above the keyboard and keeps its right side. The hint row's buttons stand in for the list.
15. **What stays.**
    - Release builds still get an empty shell.
    - The game still pauses while the Console is open, and the Console still restores the pause state it found.
    - `execute()` keeps its shape, so `tools/screenshot.gd`, `tools/simulate.gd` and `tools/play_check.sh` work unchanged.
    - `covers()` keeps its meaning.
16. **Tests** in `tests/test_console.gd`, through functions that need no panel:
    - An unknown group asserts.
    - A missing argument answers the usage, and the command doesn't run.
    - An unknown name suggests close names.
    - Completion of a name and of an argument.
    - The values offered for `<x>`, `<x|a>`, `<1-5>` and `a|b`.
    - A toggle's state follows its command, and a toggle goes with its node.
    - The output keeps 500 lines.
    - The history keeps a repeated line once.
    - A values callback goes when its node leaves the tree.
    - `clear` empties the output.
    - History walks back and forth.

    The existing register tests are updated to the new call shape.
17. **Docs.** In `docs/agents/godot-conventions.md`:
    - The Console paragraph gets the new `register()` shape, the groups, `register_values()` and `register_toggle()`.
    - The ConversationView paragraph is unchanged.

    `GLOSSARY.md` doesn't change, because the Console isn't a domain term (as decided in `console-commands`).

## Decisions

- **The group is an argument, not the registering script.** Aggro's `aggro` belongs in Draw with `collisions` and `nav`, and a script's name ("build.gd") is no group.
- **A fixed group list that asserts.** The list's order is the order people learn, and a typo in a group name fails loudly instead of making a new group.
- **Usage and help are separate.** Today's help strings start with the usage, which `help` then shows twice. Rewriting every call once is clearer than parsing those strings.
- **The Console checks only that enough words were given.** Types and values stay each command's own check, as today.
- **Opening by key focuses the field, by tap it doesn't.** This needs no knowledge of the Device in use (a HUD node), and it keeps the keyboard down on the iPhone until a typed word is needed.
- **A toggle's state comes from a callback, not from its reply.** Reading 'on' or 'off' from the reply would leave the dot unknown until the first tap, and it would break when a reply's words change. Settled with the developer on 2026-12-18, along with three more choices: no Node values, a 500-line output cap, and a history that keeps a repeated line once.
- **A dark, monospace look of its own.** The Console is a developer tool, so it doesn't use the game's paper look.

## Branches

The Conversation work on `claude/dialog-play` is not merged yet. It adds `covers()` and the `listener` command, which goes in the Conversation group. Whichever branch lands second takes the other's Console changes.
