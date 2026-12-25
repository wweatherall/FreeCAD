"""Bridge between the browser page and Napkin's worker inside the slim FreeCAD wasm build.

worker.js writes Napkin's worker/*.py into /napkin/worker, calls start(), then for each request line from the page
writes it to /tmp/in.json and calls feed_file(); after every call it reads /tmp/outbox.json, a JSON list of
  {"file": "/abs/path"}   a file under a watched folder that is new or changed (sent before the reply naming it)
  {"line": "<reply>\\n"}  one reply line, exactly what serve.Worker.send would have written to the socket
tick() runs the worker's idle saves. Nothing here needs a socket: serve.Worker takes any object with sendall."""
import json
import os
import sys
import traceback

sys.dont_write_bytecode = True
NAPKIN_WORKER = "/napkin/worker"
OUTBOX = "/tmp/outbox.json"
_state = {"worker": None, "conn": None, "roots": set(), "seen": {}, "outbox": []}


class _Conn:
    """What serve.Worker sees as a window's socket."""

    def sendall(self, data):
        _scan()                                  # files first, so the page has them when the reply names them
        _state["outbox"].append({"line": data.decode("utf-8")})

    def close(self):
        pass


def _scan():
    seen = _state["seen"]
    for root in sorted(_state["roots"]):
        if not os.path.isdir(root):
            continue
        for folder, _dirs, files in os.walk(root):
            for name in files:
                path = os.path.join(folder, name)
                try:
                    st = os.stat(path)
                except OSError:
                    continue
                key = (st.st_mtime_ns, st.st_size)
                if seen.get(path) != key:
                    seen[path] = key
                    _state["outbox"].append({"file": path})


def _flush():
    with open(OUTBOX, "w") as f:
        json.dump(_state["outbox"], f)
    _state["outbox"].clear()


def watch(folder):
    """Send the page every file written under this folder (model outdirs: meshes/*.bin, materials.json...)."""
    _state["roots"].add(os.path.abspath(folder))


def start(config=None):
    config = config or {}
    if NAPKIN_WORKER not in sys.path:
        sys.path.insert(0, NAPKIN_WORKER)
    for folder in config.get("watch", []):
        os.makedirs(folder, exist_ok=True)
        watch(folder)
    import serve
    _state["worker"] = serve.Worker()
    _state["conn"] = _Conn()
    _state["worker"].connect(_state["conn"])
    _flush()


def feed_file(path):
    with open(path, encoding="utf-8") as f:
        line = f.read()
    try:
        req = json.loads(line)
        for key in ("outdir",):
            if isinstance(req.get(key), str):
                watch(req[key])
        if isinstance(req.get("model"), str):
            watch(os.path.dirname(os.path.abspath(req["model"])))
    except ValueError:
        pass                                     # the worker answers a bad line itself
    try:
        _state["worker"].handle(_state["conn"], line.rstrip("\n"))
    except Exception:
        traceback.print_exc()
    _scan()
    _flush()


def tick():
    try:
        _state["worker"].save_pending()
    except Exception:
        traceback.print_exc()
    _scan()
    _flush()
