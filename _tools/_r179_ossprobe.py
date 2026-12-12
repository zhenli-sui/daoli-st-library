# -*- coding: utf-8 -*-
"""A 路径探针：在许可白名单仓里找「能独立编译的纯函数」ST 文件。"""
import os, io, re, subprocess, json, collections

ANSI = re.compile(r"\x1b\[[0-9;]*m")
PLC = r"C:\Library\_tools\rusty\plc.exe"
STUB = r"C:\Library\_tools\rusty\iec_std_stub.st"
CACHE = r"C:\Library\_oss_cache"

WHITE = {"MIT", "APACHE-2.0", "BSD-2-CLAUSE", "BSD-3-CLAUSE", "ISC", "MPL-2.0",
         "CC0-1.0", "EPL-2.0", "WTFPL", "UNLICENSE"}


def lic_map():
    p = r"C:\Library\_Staging_Raw\repo_queue.jsonl"
    m = {}
    for l in io.open(p, encoding="utf-8"):
        if l.strip():
            r = json.loads(l)
            m[r["repo"].replace("/", "__")] = (r["lic"], r["repo"])
    return m


def check(path):
    r = subprocess.run([PLC, "--check", STUB, path], capture_output=True, text=True,
                       encoding="utf-8", errors="ignore")
    o = ANSI.sub("", (r.stdout or "") + (r.stderr or ""))
    return r.returncode, o


def main():
    lm = lic_map()
    repos = [d for d in os.listdir(CACHE) if d in lm and str(lm[d][0]).upper() in WHITE]
    rows = []
    for d in sorted(repos):
        base = os.path.join(CACHE, d)
        for dp, dn, fn in os.walk(base):
            for f in fn:
                if not f.lower().endswith(".st"):
                    continue
                fp = os.path.join(dp, f)
                try:
                    s = io.open(fp, encoding="utf-8", errors="ignore").read()
                except Exception:
                    continue
                if len(s) < 400 or len(s) > 40000:
                    continue
                if "FUNCTION_BLOCK" in s or "METHOD" in s or "INTERFACE" in s:
                    continue
                nfn = len(re.findall(r"(?im)^\s*FUNCTION\s+[A-Za-z_]", s))
                if nfn < 1 or nfn > 3:
                    continue
                rc, o = check(fp)
                rows.append((rc, d, f, fp, len(s), "error[" in o))
    ok = [r for r in rows if r[0] == 0 and not r[5]]
    print("扫描 %d 文件｜可直接编译 %d 件" % (len(rows), len(ok)))
    by = collections.Counter(r[1] for r in ok)
    for k, v in by.most_common(10):
        print("  %3d  %s  (%s)" % (v, k, lm[k][0]))
    json.dump([{"repo": r[1], "license": lm[r[1]][0], "file": r[3], "bytes": r[4]} for r in ok],
              io.open(r"C:\Library\_Staging_Raw\2026-12-12\_oss_pure_ok.json", "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    main()
