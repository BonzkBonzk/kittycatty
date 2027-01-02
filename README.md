# art-auto

Draft pictures for KittyCatty. Nothing here is in the game.

Push `prompts/<batch>/<name>.txt` to this branch and GitHub Actions draws
`out/<batch>/<name>.png`, then writes the result and the estimated cost to
`log/runs.md`. `prompts/style.txt` is added
to every prompt, and lines `@ref path` choose the reference pictures. At most 12
pictures a run, a budget in `tools/draw.py`, no automatic retries, and a picture
that exists is never drawn again. To redraw, add a new name such as `name-v2.txt`.

Two repository secrets are needed: `OPENAI_API_KEY` and `OPENAI_BASE_URL` (the
server's https address). Never put either in a file, log or commit. Without both,
nothing is sent.
