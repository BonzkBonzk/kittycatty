# art-auto

Draft pictures for KittyCatty. Nothing here is in the game.

Push `prompts/<batch>/<name>.txt` to this branch and GitHub Actions draws
`out/<batch>/<name>.png`, then writes the result and the estimated cost to
`log/runs.md`. `prompts/style.txt` is added
to every prompt, and lines `@ref path` at the top
choose the reference pictures (always start with
`refs/matte.png`, the game's own matte items; `style_reference.png` has shiny
highlights and teaches gloss). At most 12 pictures a run, four at a time; the rest wait for the
next push that changes `prompts/`. No automatic retries, and a picture
that exists is never drawn again. To redraw, add a new name such as `name-v2.txt`.

Two repository secrets are needed: `OPENAI_API_KEY` and `OPENAI_BASE_URL` (the
server's https address). Never put either in a file, log or commit. Without both,
nothing is sent.

## Questions in text

Push `asks/<name>.json` and the answer comes back in `answers/<name>.md`
(log in `log/asks.md`, at most 4 a run):

    {"model": "gpt-6-luna", "instruction": "...",
     "files": ["main:godot/yard.gd"], "images": ["out/fix-1/fish.png"]}

Models: `gpt-6-luna` (default, cheapest), `gpt-6.1-terra`, `gpt-6.2-sol`, `gpt-6.3-astra`
(strongest, dear). Use it for a blind look at pictures or motion frames and for
pointing out mistakes in code we wrote. It never writes the game's code. Check every
answer yourself; it is an opinion, not an instruction. Everything here is public, so
put only game material in a request.

## Finished, not in the game yet

`ready/` holds the 39 finished pictures (background cleaned, cropped, at most 800 px):
`treats`, `grow` (planting), `finds` (what the cat brings home), `wear` (on the cat's
head or neck). Use these, not the files in `out/`, where older shiny versions remain.

## What it is for

Use it for objects, plants and small finds. Not for the cat, its motion, code, story or music.
How to put a picture in the game: see CLAUDE.md on main.
