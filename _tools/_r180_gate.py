# -*- coding: utf-8 -*-
"""R180 逐件编译闸 + 撞名闸 + 归档工具。

用法:
  python _r180_gate.py --gate <file1> [<file2> ...]
  python _r180_gate.py --collide <spec_module>       # 起名前语义/名称三层比对
  python _r180_gate.py --order <f1> <f2> ...         # 换序复测（stub 位置对调）
  python _r180_gate.py --neg                         # 负向对照
"""
import io
import os
import re
import subprocess
import sys
import json

LIB = r"C:\Library"
PLC = r"C:\Library\_tools\rusty\plc.exe"
STUB = r"C:\Library\_tools\rusty\iec_std_stub.st"
ANSI = re.compile(r"\x1b\[[0-9;]*m")

# 域级（伞形）标签：只表示行业归属，不表示具体工程语义，参与 L3 判定会造成大量误判。
# L3 只在「具体标签」（设备/工质/量纲）交集 ≥2 时判撞名，伞形标签先剔除。
UMBRELLA = set("""钢铁 冶金 化工 炼油 石化 电力 电网 玻璃 水泥 陶瓷 耐火 焦化 造纸 纺织 印刷 橡塑
制药 食品 包装 物流 仓储 汽车 锂电 光伏 风电 储能 配电 矿山 港口 船舶 机床 农业 医疗
透析 锅炉 窑 环保 水务 水处理 能源 制造 过程 设备 产线 工业 industry process equipment
factory clean-room original-author mit l2-verified""".split())


def _run(args):
    p = subprocess.run(args, capture_output=True, text=True, encoding="utf-8",
                       errors="replace", cwd=LIB)
    return p.returncode, ANSI.sub("", p.stdout or ""), ANSI.sub("", p.stderr or "")


def check(path, stub_first=True):
    path = os.path.abspath(path)
    if not os.path.exists(path):
        return dict(path=path, ok=False, rc=-1, why="missing")
    args = [PLC, "--check", STUB, path] if stub_first else [PLC, "--check", path, STUB]
    rc, so, se = _run(args)
    blob = so + "\n" + se
    errs = [l.strip() for l in blob.split("\n") if "error[" in l]
    locs = [l.strip() for l in blob.split("\n") if "┌─" in l]
    size = os.path.getsize(path)
    ok = (rc == 0 and not errs and size > 400)
    why = ""
    if rc != 0:
        why = "rc=%d" % rc
    elif errs:
        why = errs[0][:150]
    elif size <= 400:
        why = "size=%d" % size
    return dict(path=path, ok=ok, rc=rc, why=why, errs=errs[:4], locs=locs[:4], size=size,
                name=os.path.basename(path)[:-3])


def _reg_keys():
    reg = json.load(io.open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))
    comps = reg["components"]
    ck = lambda s: re.sub(r"[^a-z0-9]", "", (s or "").lower())
    core = lambda s: re.sub(r"^(FC|FB|ST|PRG|I|E)_DL_", "", s or "", flags=re.I)
    names = {ck(c["name"]): c for c in comps}
    cores = {}
    for c in comps:
        cores.setdefault(ck(core(c["name"])), []).append(c["name"])
    tagmap = []
    for c in comps:
        ts = set(str(t).lower() for t in (c.get("function_tags") or []) if not isinstance(t, dict))
        tagmap.append((c["name"], ts))
    return names, cores, tagmap, ck, core


def collide(specs):
    names, cores, tagmap, ck, core = _reg_keys()
    bad = []
    for s in specs:
        nm = s["n"]
        k, cr = ck(nm), ck(core(nm))
        hits = []
        if k in names:
            hits.append("L1 名称全等→" + names[k]["name"])
        if cr in cores:
            hits.append("L2 去前缀同名→" + cores[cr][0])
        if not hits:
            for c in cores:
                if len(c) >= 12 and (c in cr or cr in c):
                    hits.append("L2b 子串容纳→" + cores[c][0])
                    break
        if not hits:
            ts = set(str(t).lower() for t in s.get("tags", [])) - UMBRELLA
            best, bname = 0, ""
            for en, ets in tagmap:
                n = len(ts & (ets - UMBRELLA))
                if n > best:
                    best, bname = n, en
            if best >= 2:
                hits.append("L3 具体标签交集=%d→%s" % (best, bname))
        if hits:
            bad.append((nm, hits))
    return bad


def main():
    a = sys.argv[1:]
    if not a:
        print("need mode")
        return 1
    if a[0] == "--gate":
        files = a[1:]
    elif a[0] == "--order":
        files = a[1:]
    elif a[0] == "--collide":
        mod = a[1]
        sys.path.insert(0, os.path.dirname(os.path.abspath(mod)))
        import importlib.util
        sp = importlib.util.spec_from_file_location("m", mod)
        m = importlib.util.module_from_spec(sp)
        sp.loader.exec_module(m)
        bad = collide(m.SPECS)
        print("候选 %d ｜ 撞名 %d" % (len(m.SPECS), len(bad)))
        for nm, h in bad:
            print("  ✗", nm, "｜", " ; ".join(h))
        return 0
    elif a[0] == "--neg":
        files = []
    else:
        print("bad mode")
        return 1

    if a[0] == "--neg":
        base = r"C:\Library\_Staging_Raw\_r180_neg"
        os.makedirs(base, exist_ok=True)
        files = sorted(os.path.join(base, f) for f in os.listdir(base) if f.endswith(".st"))
    res = []
    for f in files:
        r = check(f, stub_first=(a[0] != "--order"))
        res.append(r)
        if not r["ok"]:
            print("FAIL %-42s %s" % (r["name"], r["why"]))
            for e in r["errs"]:
                print("      ", e)
            for l in r["locs"]:
                print("      ", l)
    ok = sum(1 for r in res if r["ok"])
    print("== %s: %d/%d PASS" % (a[0], ok, len(res)))
    return 0 if ok == len(res) else 1


if __name__ == "__main__":
    sys.exit(main())
