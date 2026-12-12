# -*- coding: utf-8 -*-
"""三条采集路径健康度 + 计数（R179 建立）

口径：独立语义（去重后 name 小写去分隔符），不是文件数。
路径判定看 origin.mode：
  A 开源收集：imported-oss / import / oss-* / harvested
  B C2ST：original-cport / c2st / c-transpile
  C 虚拟场景：scenario-synth / scenario
  AUTHOR 主线：original-author / self-authored / internal / *-cleanroom
"""
import json, io, os, re, collections, sys

ROOT = r"C:\Library"
REG = os.path.join(ROOT, "INDEX_REGISTRY.json")


def keyof(name):
    return re.sub(r"[^a-z0-9]", "", (name or "").lower())


def classify(mode):
    m = (mode or "").lower()
    if any(t in m for t in ("imported-oss", "import", "oss", "harvest")):
        return "A_OSS"
    if any(t in m for t in ("cport", "c2st", "transpile", "c-to-st")):
        return "B_C2ST"
    if any(t in m for t in ("scenario", "synth", "vscene")):
        return "C_SCEN"
    return "D_AUTHOR"


def main():
    d = json.load(io.open(REG, encoding="utf-8"))["components"]
    seen = {}
    stat = collections.Counter()
    uniq = collections.Counter()
    for c in d:
        o = c.get("origin") or {}
        p = classify(o.get("mode") if isinstance(o, dict) else str(o))
        stat[p] += 1
        k = keyof(c.get("name"))
        if k not in seen:
            seen[k] = p
            uniq[p] += 1
    total_uniq = len(seen)
    print("## 三条路径计数（registry 7,0xx 口径）")
    names = {"A_OSS": "A 开源收集", "B_C2ST": "B C→ST 转译", "C_SCEN": "C 虚拟场景生成", "D_AUTHOR": "D AUTHOR 主创"}
    for k in ("A_OSS", "B_C2ST", "C_SCEN", "D_AUTHOR"):
        print("  %-16s 条目 %5d ｜ 独立语义 %5d ｜ 占比 %5.1f%%" % (
            names[k], stat[k], uniq[k], 100.0 * uniq[k] / max(total_uniq, 1)))
    print("  %-16s 条目 %5d ｜ 独立语义 %5d" % ("合计", len(d), total_uniq))

    # OSS 素材池
    oss = os.path.join(ROOT, "_oss_cache")
    repos = [x for x in os.listdir(oss) if os.path.isdir(os.path.join(oss, x))] if os.path.isdir(oss) else []
    nst = 0
    for r in repos:
        for dp, dn, fn in os.walk(os.path.join(oss, r)):
            nst += sum(1 for f in fn if f.lower().endswith((".st", ".st.txt")))
    print("\n## A 路径素材池")
    print("  _oss_cache 仓数 %d ｜ ST 源文件 %d ｜ 已登记独立语义 %d" % (len(repos), nst, uniq["A_OSS"]))

    # C2ST 台账
    led = os.path.join(ROOT, "_Staging_Raw", "C2ST", "c2st_candidates.jsonl")
    cnt = collections.Counter()
    if os.path.exists(led):
        for ln in io.open(led, encoding="utf-8"):
            ln = ln.strip()
            if not ln:
                continue
            try:
                cnt[json.loads(ln).get("status", "?")] += 1
            except Exception:
                cnt["bad"] += 1
    print("\n## B 路径台账")
    print("  " + " ｜ ".join("%s %d" % (k, v) for k, v in sorted(cnt.items())))
    print("  已登记独立语义 %d" % uniq["B_C2ST"])

    # C 路径
    print("\n## C 路径（虚拟场景）")
    print("  已登记独立语义 %d" % uniq["C_SCEN"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
