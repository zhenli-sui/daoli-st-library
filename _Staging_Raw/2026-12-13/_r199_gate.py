# -*- coding: utf-8 -*-
"""R198 逐件闸：rc + stdout/stderr 同读，剥 ANSI，error 行与文件定位行配对。--order 换序复测。"""
import io
import json
import os
import re
import subprocess
import sys

LIB = r"C:\Library"
PLC = r"C:\Library\_tools\rusty\plc.exe"
STUB = r"C:\Library\_tools\rusty\iec_std_stub.st"
ANSI = re.compile(r"\x1b\[[0-9;]*m")
TODAY = "2026-12-13"
MAN = ["r183_written_R199C.json", "r183_written_R199D.json"]


def check(path, stub_first=True):
    path = os.path.abspath(path)
    if not os.path.exists(path):
        return dict(name=os.path.basename(path)[:-3], ok=False, rc=-1, why="missing",
                    errs=[], locs=[], size=0)
    args = [PLC, "--check", STUB, path] if stub_first else [PLC, "--check", path, STUB]
    p = subprocess.run(args, capture_output=True, text=True, encoding="utf-8",
                       errors="replace", cwd=LIB)
    blob = ANSI.sub("", (p.stdout or "") + "\n" + (p.stderr or ""))
    errs = [l.strip() for l in blob.split("\n") if "error[" in l]
    locs = [l.strip() for l in blob.split("\n") if "\u250c\u2500" in l]
    warns = [l.strip() for l in blob.split("\n") if "warning[" in l]
    size = os.path.getsize(path)
    ok = (p.returncode == 0 and not errs and size > 400)
    why = ""
    if p.returncode != 0:
        why = "rc=%d" % p.returncode
    elif errs:
        why = errs[0][:160]
    elif size <= 400:
        why = "size=%d" % size
    return dict(name=os.path.basename(path)[:-3], path=path, ok=ok, rc=p.returncode,
                errs=errs[:4], locs=locs[:4], warns=warns[:3], size=size, why=why)


def main():
    files = []
    for f in MAN:
        files += [x["path"] for x in json.load(
            io.open(os.path.join(LIB, "_Staging_Raw", TODAY, f), encoding="utf-8"))]
    order = "--order" in sys.argv
    step = 1
    if order:
        for a in sys.argv[2:]:
            if a.isdigit():
                step = int(a)
        files = files[::step]
    res = [check(f, stub_first=(not order)) for f in files]
    npass = sum(1 for r in res if r["ok"])
    for r in res:
        if not r["ok"]:
            print("FAIL %-44s %-30s %s" % (r["name"], r["why"], " | ".join(r["errs"])))
            for l in r["locs"]:
                print("       ", l)
        for w in r.get("warns", []):
            print("WARN %-44s %s" % (r["name"], w))
    print("闸门 %d/%d PASS ｜ 顺序=%s ｜ 件数=%d" % (npass, len(res),
                                                "逆序(stub后置)" if order else "正序", len(res)))
    jf = os.path.join(LIB, "_Staging_Raw", TODAY,
                      "r199_gate_order.json" if order else "r199_gate_std.json")
    json.dump(res, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0 if npass == len(res) else 1


if __name__ == "__main__":
    sys.exit(main())
