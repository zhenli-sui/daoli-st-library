# -*- coding: utf-8 -*-
"""R187 核验：逐件闸门 / 换序 / 归桶 / 撞名复查 / 验收向量导出 / 体积。"""
import io, json, os, sys

sys.path.insert(0, r"C:\Library\_tools")
sys.path.insert(0, r"C:\Library")
import _r180_gate as GT
import unit_audit as UA

LIB = r"C:\Library"
JFS = [os.path.join(LIB, "_Staging_Raw", "2026-12-13", "r183_written_R187C.json"),
       os.path.join(LIB, "_Staging_Raw", "2026-12-13", "r183_written_R187D.json")]
items = []
for jf in JFS:
    items += json.load(io.open(jf, encoding="utf-8"))
print("written 条目 %d（C %d / D %d）" % (
    len(items), len(json.load(io.open(JFS[0], encoding="utf-8"))),
    len(json.load(io.open(JFS[1], encoding="utf-8")))))

fail = []
for it in items:
    p = it["path"]
    r = GT.check(p)
    ok = r.get("ok") and os.path.exists(p) and os.path.getsize(p) > 400
    if not ok:
        fail.append((it["name"], r))
print("[GATE] PASS %d/%d" % (len(items) - len(fail), len(items)))
for n, r in fail:
    print("   x %-44s rc=%s why=%s errs=%s" % (n, r.get("rc"), r.get("why"), r.get("errs")))

sub = items[:8]
of = []
for it in sub:
    r = GT.check(it["path"], stub_first=False)
    if not (r.get("ok") and not r.get("errs")):
        of.append((it["name"], r))
print("[ORDER] PASS %d/%d" % (len(sub) - len(of), len(sub)))
for n, r in of:
    print("   x %s rc=%s errs=%s" % (n, r.get("rc"), r.get("errs")))

buck = {}
for it in items:
    b = UA.bucket_of({"category": it["cat"], "name": it["name"], "function_tags": it["tags"]})
    buck[b] = buck.get(b, 0) + 1
    print("   %-44s %-12s -> %s" % (it["name"], it["cat"], b))
print("[BUCKET] " + " ".join("%s+%d" % (k, v) for k, v in sorted(buck.items())))

sp = [{"n": it["name"], "tags": it["tags"]} for it in items]
bad = GT.collide(sp)
print("[COLLIDE] 命中 %d" % len(bad))
for n, h in bad:
    print("   x %-44s %s" % (n, " ; ".join(h)))

for it in items:
    print("   VEC %-44s %s" % (it["name"], it.get("acc")))

sz = [(it["name"], os.path.getsize(it["path"])) for it in items]
print("[SIZE] min %d B / max %d B" % (min(s for _, s in sz), max(s for _, s in sz)))
print("FAIL=%d ORDERFAIL=%d COLLIDE=%d" % (len(fail), len(of), len(bad)))
