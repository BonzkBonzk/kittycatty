# art-auto

Draft pictures for KittyCatty. Nothing here is in the game.

Push `prompts/<batch>/<name>.txt` to this branch and GitHub Actions draws
`out/<batch>/<name>.png`, then writes the result and the estimated cost to
`log/runs.md`. At most 5 pictures a run, no automatic retries, and a picture
that exists is never drawn again. To redraw, add a new name such as `name-v2.txt`.

The key is the repository secret `OPENAI_API_KEY`. Never put it in a file.
