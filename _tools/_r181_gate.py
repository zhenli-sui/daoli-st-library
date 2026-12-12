# -*- coding: utf-8 -*-
"""R181 逐件闸：读 written.json → 逐件编译（单进程 jobs=1）→ 汇总。
用法: python _r181_gate.py <written.json> [--order N] [--neg]
"""
import io
import json
import os
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_gate as GT


def main():
    a = sys.argv[1:]
    if a and a[0] == "--neg":
        base = r"C:\Library\_Staging_Raw\_r180_neg"
        files = sorted(os.path.join(base, f) for f in os.listdir(base) if f.endswith(".st"))
        ok = 0
        for f in files:
            r = GT.check(f)
            codes = [e.split("error[")[1][:3] for e in r["errs"] if "error[" in e]
            print("%-32s rc=%d errs=%s size=%d" % (os.path.basename(f), r["rc"], codes, r["size"]))
            ok += 1 if r["errs"] else 0
        print("负向 %d/%d 真实出码" % (ok, len(files)))
        return 0
    jf = a[0]
    d = json.load(io.open(jf, encoding="utf-8"))
    res, fails = [], []
    for x in d:
        r = GT.check(x["path"])
        r["name"] = x["name"]
        res.append(r)
        if not r["ok"]:
            fails.append(r)
            print("FAIL %-42s %s" % (r["name"], r["why"]))
            for e in r["errs"]:
                print("      ", e)
            for l in r["locs"]:
                print("      ", l)
    print("== 逐件闸 %d/%d PASS ｜ 平均 %d B" % (len(res) - len(fails), len(res),
                                                sum(r["size"] for r in res) / max(1, len(res))))
    if "--order" in a:
        n = int(a[a.index("--order") + 1])
        sub = d[:n]
        bad = 0
        for x in sub:
            r = GT.check(x["path"], stub_first=False)
            if not r["ok"]:
                bad += 1
                print("ORDER FAIL", x["name"], r["why"])
        print("== 换序复测 %d/%d" % (len(sub) - bad, len(sub)))
    return 0 if not fails else 1


if __name__ == "__main__":
    sys.exit(main())
