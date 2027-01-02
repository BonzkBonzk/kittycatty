"""Draws prompts/<batch>/<name>.txt to out/<batch>/<name>.png.

Runs in GitHub Actions only. Skips pictures that exist, makes at most MAX per
run, a few at once, and stops at the first error without trying again. The server address is a
secret too: nothing printed or logged may hold it.
"""
import base64, concurrent.futures, datetime, json, os, pathlib, re, sys, threading, urllib.error, urllib.parse, urllib.request, uuid

MODEL = "gpt-image-2.6-sunburst"
MAX = 12
AT_ONCE = 4
FIELDS = {
    "model": MODEL,
    "background": "transparent",
    "output_format": "png",
    "size": "1024x1024",
    "quality": "high",
    "n": "1",
}
# US dollars per million tokens: picture out, picture in, text in
PRICE = (30, 8, 5)
HIDE = []
LOG = "log/runs.md"


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a):
        return None


opener = urllib.request.build_opener(NoRedirect)


def scrub(text):
    """Take the key, the server and addresses out of anything that gets written down."""
    text = re.sub(r"https?://\S+", "[address]", str(text))
    for h in HIDE:
        text = re.sub(re.escape(h), "[hidden]", text, flags=re.I)
    text = re.sub(r"sk-\S+", "[key]", text)
    text = re.sub(r"\S+@\S+", "[mail]", text)
    return re.sub(r"\b\d{1,3}(\.\d{1,3}){3}\b", "[address]", text)


def clean(text):
    return scrub(" ".join(str(text).split()))[:300]


def say(text):
    text = clean(text)
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M")
    print(text)
    pathlib.Path("log").mkdir(exist_ok=True)
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(f"- {now} UTC run {os.environ.get('GITHUB_RUN_NUMBER', '?')}: {text}\n")


def why(e):
    if isinstance(e, urllib.error.HTTPError):
        if 300 <= e.code < 400:
            return f"HTTP {e.code}, the server sends us to another address, not followed"
        if e.code == 401:  # the message can quote part of the key
            return "HTTP 401, the server does not accept the key"
        try:
            err = json.load(e)["error"]
            return f"HTTP {e.code}, {err.get('code')}: {err.get('message')}"
        except Exception:
            return f"HTTP {e.code}, no message"
    reason = getattr(e, "reason", e)
    if isinstance(reason, TimeoutError):
        return "timed out"
    if isinstance(e, urllib.error.URLError):
        return f"GitHub's machine cannot reach the server ({type(reason).__name__})"
    return type(e).__name__


def base_url(raw):
    """The address ending in /v1, or None if it is not a plain https address."""
    u = urllib.parse.urlsplit(raw)
    if u.scheme.lower() != "https" or not u.hostname or u.username or u.query or u.fragment:
        return None
    path = u.path.rstrip("/")
    return f"https://{u.netloc}{path if path.endswith('/v1') else path + '/v1'}"


def body(text):
    """Lines "@ref path" name the reference pictures; prompts/style.txt is added to every prompt."""
    refs = re.findall(r"^@ref (\S+)$", text, flags=re.M) or ["style_reference.png"]
    prompt = re.sub(r"^@ref \S+\n?", "", text, flags=re.M).strip()
    style = pathlib.Path("prompts/style.txt")
    if style.exists():
        prompt += "\n" + style.read_text(encoding="utf-8").strip()
    b = uuid.uuid4().hex
    parts = []
    for k, v in {**FIELDS, "prompt": prompt}.items():
        parts.append(f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    for r in refs:
        parts.append(
            f'--{b}\r\nContent-Disposition: form-data; name="image[]"; filename="{pathlib.Path(r).name}"\r\n'
            "Content-Type: image/png\r\n\r\n".encode() + pathlib.Path(r).read_bytes() + b"\r\n")
    parts.append(f"--{b}--\r\n".encode())
    return b"".join(parts), f"multipart/form-data; boundary={b}"


def picture(item):
    if item.get("b64_json"):
        return base64.b64decode(item["b64_json"])
    # some servers answer with a link; fetched without the key
    if not item["url"].startswith("https://"):
        raise ValueError("picture link is not https")
    with opener.open(urllib.request.Request(item["url"], headers={"User-Agent": "kittycatty-draw"}), timeout=120) as r:
        return r.read()


def connect():
    """(address ending in /v1, headers), or an exit code when a secret is missing or wrong."""
    key = os.environ.get("OPENAI_API_KEY", "").strip()
    raw = os.environ.get("OPENAI_BASE_URL", "").strip()
    missing = [n for n, v in (("OPENAI_API_KEY", key), ("OPENAI_BASE_URL", raw)) if not v]
    if missing:
        say(f"Missing secret: {', '.join(missing)}. Nothing sent, nothing spent.")
        return 0
    HIDE.extend([key, raw])
    base = base_url(raw)
    if not base:
        say("OPENAI_BASE_URL is not a plain https:// address. Nothing sent, nothing spent.")
        return 1
    host = urllib.parse.urlsplit(base).hostname
    HIDE.extend([base, host, *[p for p in host.split(".") if len(p) > 3]])

    return base, {"Authorization": "Bearer " + key, "User-Agent": "kittycatty-draw"}


def main():
    pathlib.Path("out").mkdir(exist_ok=True)
    pathlib.Path("out/.gitkeep").touch()
    got = connect()
    if isinstance(got, int):
        return got
    base, head = got
    todo = []
    for p in sorted(pathlib.Path("prompts").glob("*/*.txt")):
        out = pathlib.Path("out") / p.parent.name / (p.stem + ".png")
        if not out.exists():
            todo.append((p, out))
    if not todo:
        say("Secrets found. No new prompts, nothing drawn.")
        return 0

    limit = MAX
    try:
        with opener.open(urllib.request.Request(base + "/models", headers=head), timeout=30) as r:
            ids = [str(m.get("id")) for m in json.load(r)["data"]]
        images = [i for i in ids if "gpt-image" in i]
        if MODEL in images:
            say(f"Model list: {MODEL} is offered.")
        else:
            limit = 1
            say(f"Model list: {MODEL} not listed, other picture models: {', '.join(images) or 'none'}. Trying one picture.")
    except urllib.error.HTTPError as e:
        say("Model list failed: " + why(e))
        if e.code == 401 or e.code < 400:
            return 1
        limit = 1
    except (urllib.error.URLError, TimeoutError) as e:
        say("Model list failed: " + why(e) + ". Nothing drawn, nothing spent.")
        return 1
    except Exception as e:
        limit = 1
        say("Model list not readable: " + type(e).__name__ + ". Trying one picture.")

    failed = threading.Event()

    def draw(job):
        p, out = job
        if failed.is_set():
            return
        try:
            data, kind = body(p.read_text(encoding="utf-8"))
            req = urllib.request.Request(base + "/images/edits", data=data, headers={**head, "Content-Type": kind})
            with opener.open(req, timeout=600) as r:
                res = json.load(r)
            png = picture(res["data"][0])
        except Exception as e:
            failed.set()
            say(f"{out}: failed, {why(e)}")
            return
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(png)
        u = res.get("usage") or {}
        d = u.get("input_tokens_details") or {}
        usd = (u.get("output_tokens", 0) * PRICE[0] + d.get("image_tokens", 0) * PRICE[1]
               + d.get("text_tokens", 0) * PRICE[2]) / 1e6
        say(f"{out}: drawn, " + (f"about US${usd:.3f} at OpenAI's prices" if u else "cost not given")
            + ("" if png.startswith(b"\x89PNG") else ", but the file is not a PNG"))

    with concurrent.futures.ThreadPoolExecutor(AT_ONCE) as pool:
        list(pool.map(draw, todo[:limit]))
    if failed.is_set():
        return 1
    if len(todo) > limit:
        say(f"{len(todo) - limit} prompts left for the next run (limit {limit}).")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as e:  # a traceback could show the address
        say("Stopped: " + type(e).__name__)
        sys.exit(1)
