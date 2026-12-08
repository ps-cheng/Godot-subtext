# assets/sfx — drop-in sound replacements

Put a file here named after a sound and it replaces the synthesized one
(`.wav`, `.ogg` or `.mp3`; checked in that order). No code changes needed.
Open the project once in the Godot editor (or `--headless --import`) so the files get imported.

| name | when |
|---|---|
| `notify`     | a human message arrived (once per message) |
| `iris_reply` | IRIS replied (once per reply; a short typing burst, 0.2–0.8 s) |
| `click`      | any button |
| `error`      | failed mark / failed inference / game over |
| `clue`       | clue marked |
| `success`    | hypothesis formed / chapter end |
| `hum`        | ambient loop (set to loop automatically) |
| `tick0` `tick1` `tick2` | single key taps (only ingredients of the synthesized `iris_reply`) |

Details: docs/UI說明.md ("音效"). Same sound is never played twice within `MIN_GAP` (sfx.gd).
