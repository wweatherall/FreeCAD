# Replays William's five-panel door op log through Napkin's own worker code inside the wasm build.
import sys, os, json, time
sys.path.insert(0, "/napkin/worker"); sys.dont_write_bytecode = True
os.makedirs("/tmp/door", exist_ok=True)
from serve import run_sync
import export, session as _session
# The preview has no TechDraw; Napkin asks FreeCAD for drawing pages by type name, which fails when the type
# isn't built. Test-only patch until Napkin guards it.
export.refresh_plan_sources = lambda doc: None; _session.refresh_plan_sources = lambda doc: None
from session import Session
d = json.load(open("/napkin/tests/door/william-five-panel-door.json"))
ops = [s["op"] for s in d["steps"]]
t = time.time()
s = Session("/tmp/door/model.FCStd", fresh=True)
res, _ = run_sync(s, {"oplog": {"ops": ops, "units": "mm"}, "outdir": "/tmp/door", "drawing": False})
ok = sum(1 for e in res["ops"] if e["status"] == "ok")
print(f"DOOR: {ok}/{len(res['ops'])} ops ok, sync {res.get('total_ms')} ms, wall {time.time()-t:.1f} s")
for e in res["ops"]:
    if e["status"] != "ok": print("FAILED", e["id"], e.get("message"))
meshes = os.listdir("/tmp/door/meshes") if os.path.isdir("/tmp/door/meshes") else []
print("meshes written:", len(meshes), "bytes:", sum(os.path.getsize("/tmp/door/meshes/" + m) for m in meshes))
s.save("/tmp/door"); print("saved", os.path.getsize("/tmp/door/model.FCStd"), "bytes")
