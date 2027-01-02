"""Draws prompts/<batch>/<name>.txt to out/<batch>/<name>.png with OpenAI.

Runs in GitHub Actions only. Skips pictures that exist, makes at most MAX per
run, and stops at the first error without trying again.
"""
import base64, datetime, json, os, pathlib, re, sys, urllib.error, urllib.request, uuid

URL = "https://api.openai.com/v1/images/edits"
MAX = 5
FIELDS = {
    "model": "gpt-image-2.6-sunburst",
    "background": "transparent",
    "output_format": "png",
    "size": "1024x1024",
    "quality": "high",
    "n": "1",
}
# US dollars per million tokens: picture out, picture in, text in
PRICE = (30, 8, 5)


def say(text, key=""):
    if key:
        text = text.replace(key, "[key]")
    text = re.sub(r"sk-\S+", "[key]", " ".join(text.split()))
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M")
    print(text)
    pathlib.Path("log").mkdir(exist_ok=True)
    with open("log/runs.md", "a", encoding="utf-8") as f:
        f.write(f"- {now} UTC run {os.environ.get('GITHUB_RUN_NUMBER', '?')}: {text}\n")


def body(prompt):
    b = uuid.uuid4().hex
    parts = []
    for k, v in {**FIELDS, "prompt": prompt}.items():
        parts.append(f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    parts.append(
        f'--{b}\r\nContent-Disposition: form-data; name="image[]"; filename="style_reference.png"\r\n'
        "Content-Type: image/png\r\n\r\n".encode()
        + pathlib.Path("style_reference.png").read_bytes() + b"\r\n")
    parts.append(f"--{b}--\r\n".encode())
    return b"".join(parts), f"multipart/form-data; boundary={b}"


def main():
    pathlib.Path("out").mkdir(exist_ok=True)
    pathlib.Path("out/.gitkeep").touch()
    key = os.environ.get("OPENAI_API_KEY", "").strip()
    if not key:
        say("No OPENAI_API_KEY secret. Nothing drawn, nothing spent.")
        return 0
    todo = []
    for p in sorted(pathlib.Path("prompts").glob("*/*.txt")):
        out = pathlib.Path("out") / p.parent.name / (p.stem + ".png")
        if not out.exists():
            todo.append((p, out))
    if not todo:
        say("Key found. No new prompts, nothing drawn.")
        return 0
    for p, out in todo[:MAX]:
        data, kind = body(p.read_text(encoding="utf-8").strip())
        req = urllib.request.Request(
            URL, data=data, headers={"Authorization": "Bearer " + key, "Content-Type": kind})
        try:
            with urllib.request.urlopen(req, timeout=600) as r:
                res = json.load(r)
            png = base64.b64decode(res["data"][0]["b64_json"])
        except urllib.error.HTTPError as e:
            try:
                err = json.load(e)["error"]
                msg = f"{err.get('code')}: {err.get('message')}"
            except Exception:
                msg = "no message"
            # a 401 message can quote part of the key
            say(f"{out}: failed, HTTP {e.code}" + ("" if e.code == 401 else f", {msg}"), key)
            return 1
        except Exception as e:
            say(f"{out}: failed, {type(e).__name__}", key)
            return 1
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(png)
        u = res.get("usage") or {}
        d = u.get("input_tokens_details") or {}
        usd = (u.get("output_tokens", 0) * PRICE[0] + d.get("image_tokens", 0) * PRICE[1]
               + d.get("text_tokens", 0) * PRICE[2]) / 1e6
        say(f"{out}: drawn, about US${usd:.3f}" if u else f"{out}: drawn, cost not given", key)
    if len(todo) > MAX:
        say(f"{len(todo) - MAX} prompts left for the next run (limit {MAX}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
