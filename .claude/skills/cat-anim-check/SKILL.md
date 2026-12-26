---
name: cat-anim-check
description: Check a KittyCatty cat animation (Godot, godot/main.tscn) before showing it to the user - record the real game frame by frame at phone size, look at contact sheets, zoom on joints, check picture swaps (cuts) and engine errors, against the user's self-check list. Use after any change to a cat pose, animation, face or the pose chain, and before reporting it done.
---

# Cat animation check

The user's rule (GAME_NOTES.md, 「猫动画：我的需求」): **never show an animation with a flaw you could have seen yourself.**
They should never have to point out the same kind of problem twice. Run this whole check, fix what it finds, run it again,
and only then report. Read that section of GAME_NOTES.md first: it is the source of the list below.

Scripts are in `scripts/` next to this file (PowerShell; call them by full path). Renders go to `%TEMP%\kitty_renders\`,
not the repo.

## 0. Curve cat (godot/curve_cat.gd): automatic gate

Export only with `tools/curve/publish.sh`. It records the game, runs `tools/curve/check.py` (body size over the whole action,
leg length, sliding paws, open line ends, jumps, cropping, errors) and refuses to export on any failure. Never bypass it or
loosen a limit just to pass. Never morph outline points from one pose drawing to another: bend the skeleton (`_bend`, `_limb`), the body keeps its length and thickness. When the user points out a new kind of flaw, add a measurement for it to check.py in the same change
(2026-12-24: the sitting body was 60% of the standing one and only the user noticed). Then still watch the whole action yourself.

## 0b. Body-shape gate (any cat, any clip): run before showing anything

```
python3 tools/curve/shape.py sit  <mp4 | frame folder | png...> --out check.png   # sitting actions (petting, dozing, hissing): only the head may move
python3 tools/curve/shape.py like run <mp4> --out check.png                       # actions that deform: walk run stretch sleep_side|paws|belly|curl|flat
```

- `sit` and `like walk|run|stretch` also measure the head (ear roots, ear gap, head width and height, nose), in units of the eye distance,
  so tilting, blinking, yawning and ear flicks pass. For a still: `shape.py head sit|stand <png>`. Sleeping poses, close-up crops, and
  fat / thin / kitten / old heads have no head standard yet: write "head not measured", and `learnhead <name>` only after the user approved.
- `--crop x0:x1` keeps one side of a before/after clip. `--paw` when a front paw is lifted on purpose.
- Exit 1 = do not hand in. Fix the motion, never the limits. Limits come from clips the user approved plus a small margin,
  so breathing, weight shift and soft bounce pass.
- No standard for a new pose or body size (fat, kitten)? Then nothing was checked: say so, and compare side by side with the
  approved picture. Run `shape.py learn <name> <clip>` only after the user approved that clip.
- **New pose or new picture: measure head width against body length and height**, and compare with the same cat's approved sitting / standing
  picture (also head width against the mid cat). Far off = do not hand in. Put the numbers in the reply. Match cats by head width, not ear-tip
  distance: the kitten's ears spread wider. Curled up, the head hides the body, so it needs to be a little smaller than the sitting ratio.
- It cannot see ugly, lifeless or a wrong mood. That needs the blind review, always with the approved cat next to it (`--out` puts it on the left).

## 1. Record the real game

```powershell
& "<skill>\scripts\render.ps1" -Start stretch -Frames 170 -Size phone
& "<skill>\scripts\render.ps1" -Start stretch -Frames 170 -Size big
```

- `-Start` is a state in main.gd's ORDER (walk, idle, sleep..., sit_doze, stretch, stretch2). Taps are locked while recording.
- `phone` (390x844) is what the user sees. `big` (1100x1300) is for detail; the script puts project.godot back afterwards.
- A chain plays on its own (doze -> stretch -> stretch2 -> walk). Record from the first state through the end of the
  chain plus about 1 s, so every swap is in the recording.
- The script lists engine errors and warns about a frozen recording (many identical frames). **Errors must be 0.**
  If frozen, re-run before judging anything.
- A new PNG must be imported (`--headless --path godot --import`) before `tools/build_sleep.gd` can use it.

## 2. Look at it

1. **Overview:** `sheet.ps1 -Dir <render> -Frames <every 5-10 frames> -Scale 0.25 -Cols 8`. Read it as one movement:
   does it read as a real cat (anticipation, the action, follow-through, settling)? Does anything snap, crop or hold dead?
2. **Every picture swap:** `handoff.ps1 -Dir <render> -Cut <first frame of the new picture>`. In the overlay the heads should
   nearly coincide. Also run a sheet of cut-2 .. cut+3. Check the camera too: the cat must never be cropped at the frame edge.
3. **Joints, zoomed:** a sheet with a small crop and `-Scale 1.5`-2 at the rest frame and at the peak of each move:
   neck and chin, ear roots, where a leg or tail meets the body, the face. Look for folded, thinned, broken or doubled
   outlines and fur that shears.
4. **What moves:** `diff.ps1 -Dir <render> -A <n> -B <m>` (red = changed). Still parts must stay grey; breathing moves the
   body, not the floor or the head outline.

## 3. The self-check list (all must pass)

1. Phone size 390x844: is the action readable?
2. Every joint line zoomed: no fold, break or thin stretch.
3. Overlays (Zzz, bubbles, tears, drowsy marks) never cover ears or outlines, and only show when they mean something.
4. Same head size and body length as the walking cat (compare the head width at each swap to the walk).
5. Test the real way it is played: main.tscn, taps, the automatic chain, the web build after export.
6. Real cat anatomy and behaviour: no 违和感. Compare with real cat reference when unsure.
7. **On model (do this FIRST, before rigging or animating any new art):** put the new art next to the approved walk cat
   (`art/cat.png`) at the same scale. Same round chubby body, SHORT thick legs, head size, thick rope stroke? Fur in the right places (chest ruff in front, cheek fluff at the face sides, flow away from the
   face) and does the blank-faced head clearly face the right way? If not, stop:
   don't build on it. Prefer cutting new parts / poses out of the approved art.
8. Feet: a planted paw never slides (it only moves in a step: lift - swing - set down), never sinks under the floor
   line, never floats (the build prints `ik_miss`: anything over ~10 px is a floating paw - fix the pose).
9. Complete action: every stage a real cat goes through is there (no stage skipped by a cut), and the end pose meets the
   next one exactly (check the hand-over frames side by side).

## Mistakes made before (don't repeat)

- 2026-12-25: refusing pictures: flattened ears slid down to the sides (ear gap 2.7 eye distances, normal 1.6), head looked wide. The gate
  only measured below the head and passed; we saw it was odd and still sent it. -> the head is measured too. Anything you can already
  name as odd is fixed BEFORE sending, never sent with a note asking whether the user minds.
- 2026-12-24: petting clip: the head slid up / forward (neck 111%) and back (chest poking out) while the body stayed, so the cat
  looked like another cat. Watching frames missed it twice; there was no approved cat next to them to compare with. -> 0b.
- 2026-12-24: fat cat = the medium drawing pushed outwards. User: ugly. -> a new body size starts from the drawing the user
  already called "fat" (MAHdEHCYa_A in ART_IDS.md), checked as a still first.
- 2026-12-09: only onion-checked the swap frames (85/86, 95/96), never looked at the frames in between. A big bone
  lift (rump ry ~90) turned frame 94 into a non-cat and the user found it. -> look at EVERY frame at phone size
  (contact sheet of the whole range), not just the cuts; keep bone lifts small (ry/rx under ~25) - big poses need drawings.

- 2026-12-07: built a rig on a Canva parts sheet without comparing it to the approved cat - long thin legs, slim body,
  thin lines; the user said it looked like an alien. 2 credits and a day wasted. -> check 7.
- 2026-12-07: shipped a stretch where the whole cat glided forward (lunge by moving the body, feet sliding). -> check 8, 9.
- 2026-12-07 (later the same day): cut the walk cat into parts, then bent that one standing drawing into a sit, a bow and
  a hind-leg stretch. Body turned ~26 degrees, legs pulled far: the sit looked like falling backwards with a far leg
  sticking out behind the chest, the bow buried the face in the paws, the stretched thigh looked like rubber, the back
  outline got a notch at the tail. I broke my own "Known traps" rule (warp only ~20-30 degrees of SMALL moves) and judged
  "readable" instead of "does this look like a real cat". User: "你自己看你做了什么鬼". -> a big pose needs its own drawing;
  the rig only does the small moves between drawings. Judge every key frame full-size as a real cat, not as "readable".
- 2026-12-07 (night): checked a new sit drawing only for proportions (head size, leg length) and missed that the fur was
  in the wrong places: the big ruff grew on the back of the neck and the back, the chest was smooth, and with the blank
  face the cheek fluff made the head read as turned away. User: "它的毛发位置都不对啊 你看不到？" -> check 7 also covers
  fur: ruff on the chest/under the chin, cheek fluff at the face sides, fur flowing back from the face, tufts where the
  walk cat has them; and with the face blank, the head must still clearly face forward.
- 2026-12-08: planned new pose drawings (sit, bow) as whole baked pictures and called the variant rule "new" when the
  user restated it. The rule was already there: every cat variant (fat/medium/thin, coat colour, eyes, tail) is made by
  swapping features only, never by redrawing. -> every pose: tail cut out as its own swappable part, colours recoloured
  by one shader (fill / line / inner ear separately), face and eyes drawn by code, body size by bone scaling.
- Earlier: showed animations with flaws I had already seen ("I'll fix later"). Never show a known flaw.

## 4. Before reporting

- Fix everything found, then re-run steps 1-2 on what changed.
- Export: `godot.exe --headless --path godot --export-release "Web" D:/Kitty/kittycatty/play/index.html`.
- Update GAME_NOTES.md (CRLF file: use the Edit tool, then grep that the new lines are there), commit on a branch and open a PR (never push to main).
- The user looks at the action on the web page (play/), not in a recording: once the checks pass, merge the PR and send
  the link. Say honestly what is a known limit (for example a swap with
  no in-between drawing), not as a hidden flaw.

## Known traps

- Big poses are separate drawings swapped at the fastest moment; a mesh warp only does small moves (about 20-30 degrees).
  Pushing a warp further (head drop over ~50 px, big rotations) crushes outlines: check zoomed.
- A face shape drawn with `draw_colored_polygon` must not fold over itself (clip with `Geometry2D.intersect_polygons`),
  or the engine prints "triangulation failed" and the shape vanishes.
- PowerShell: backticks in double-quoted strings are escapes; write .gd/.tscn/project.godot without BOM (a BOM in project.godot makes the Godot project manager say the version is missing and ask to convert).
