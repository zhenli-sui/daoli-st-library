import json, os, subprocess, re, glob, sys
LIB = r"C:\Library"
R = os.path.join(LIB, "_tools", "rusty", "plc.exe")
S = os.path.join(LIB, "_tools", "rusty", "iec_std_stub.st")
STUBDIR = os.path.join(LIB, "_tools", "rusty", "_iface_stubs")

m = json.load(open(os.path.join(LIB, "_Staging_Raw", "2026-12-01", "R104_BUILD_MANIFEST.json"), encoding="utf-8"))
# 以磁盘实际位置为准（按 name 在 DL_* 下查找）
real = {}
for p in glob.glob(os.path.join(LIB, "DL_*", "*.st")):
    real[os.path.basename(p)[:-3]] = p

ifaces = sorted(glob.glob(os.path.join(STUBDIR, "*.st")))
res = []
for f in m["files"]:
    n = f["name"]
    tp = real.get(n)
    if not tp:
        res.append({"name": n, "rc": 97, "err": "PATH_NOT_FOUND"})
        continue
    deps = [i for i in ifaces if os.path.abspath(i) != os.path.abspath(tp)]
    try:
        p = subprocess.run([R, "--check", "--error-format", "clang", S] + deps + [tp],
                           capture_output=True, text=True, encoding="utf-8", errors="ignore", timeout=120)
        out = (p.stdout or "") + (p.stderr or "")
        codes = re.findall(r"error(\[?[A-Za-z0-9_]*\]?)?:\s*([^\n]*)", out)
        ecode = ""
        for c in re.findall(r"\bE\d{3}\b", out):
            ecode = c; break
        first = ecode or (out.strip().split("\n")[0][:160] if out.strip() else "")
        res.append({"name": n, "rc": p.returncode, "err": first, "raw": out[:600]})
    except subprocess.TimeoutExpired:
        res.append({"name": n, "rc": 99, "err": "TIMEOUT"})

npass = sum(1 for r in res if r["rc"] == 0)
nfail = [r for r in res if r["rc"] != 0]
print("PASS=%d FAIL=%d TOTAL=%d" % (npass, len(nfail), len(res)))
for r in nfail:
    print("FAIL %-44s rc=%s %s" % (r["name"], r["rc"], r["err"]))
json.dump(res, open(os.path.join(LIB, "_Staging_Raw", "2026-12-01", "R104_L2.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
