# -*- coding: utf-8 -*-
"""queue_mark_used.py — 开源候选队列消费记账工具（R102 新增，S0/S1 调用）

用法:
  python queue_mark_used.py --name FC_DL_XXX [--round R102] [--file DL_Algo/FC_DL_XXX.st]
  python queue_mark_used.py --stats

作用: S1 从 candidate_queue.jsonl 消费条目(参考语义/借鉴实现)入库组件后,
把对应队列行标 status=used 并记录消费轮次与组件名, 使"采→用"闭环可审计。
铁律: 先备份再改行; 禁止删行; rejected/dropped 行不可标记。
"""
import json, os, shutil, sys, time

Q = r"C:/Library/_Staging_Raw/candidate_queue.jsonl"
BAK = Q + ".bak_mark"

def load():
    rows = []
    with open(Q, encoding="utf-8") as f:
        for i, line in enumerate(f):
            line = line.strip()
            if not line:
                continue
            try:
                rows.append(json.loads(line))
            except Exception:
                rows.append({"_unparsed": line})
    return rows

def save(rows):
    shutil.copy2(Q, BAK)
    with open(Q, "w", encoding="utf-8") as f:
        for r in rows:
            if "_unparsed" in r:
                f.write(r["_unparsed"] + "\n")
            else:
                f.write(json.dumps(r, ensure_ascii=False) + "\n")

def main():
    args = sys.argv[1:]
    if "--stats" in args:
        rows = load()
        from collections import Counter
        st = Counter(r.get("status", "(none)") for r in rows)
        tier = Counter(r.get("tier", "?") for r in rows)
        used = [r for r in rows if r.get("status") == "used"]
        print("total =", len(rows), "| status =", dict(st), "| tier =", dict(tier))
        print("consumed =", len(used))
        for u in used[-10:]:
            print("  used:", u.get("repo", "?"), "->", u.get("used_by", "?"), u.get("used_round", "?"))
        mtime = time.strftime("%m-%d %H:%M", time.localtime(os.path.getmtime(Q)))
        print("queue mtime =", mtime)
        return

    name, rnd, comp_file = None, None, None
    i = 0
    while i < len(args):
        if args[i] == "--name": name = args[i+1]; i += 2
        elif args[i] == "--round": rnd = args[i+1]; i += 2
        elif args[i] == "--file": comp_file = args[i+1]; i += 2
        else: i += 1
    if not name:
        print("need --name <component-name> (or --stats)"); sys.exit(2)

    rows = load()
    hit = 0
    for r in rows:
        if r.get("status") in ("rejected", "dropped"):
            continue
        # 匹配: 组件名或其核心词根与队列条目的 repo/函数名/关键词有交集由 S1 人工判定,
        # 此处按 S1 传入的 --name 直接登记该组件消费了哪个条目由 --repo 指定时才标记
        repo = None
        j = 0
        while j < len(args):
            if args[j] == "--repo": repo = args[j+1]; j += 2
            else: j += 1
        if repo and repo.lower() in str(r.get("repo", "")).lower():
            r["status"] = "used"
            r["used_by"] = name
            r["used_round"] = rnd or "?"
            r["used_file"] = comp_file or "?"
            r["used_at"] = time.strftime("%Y-%m-%dT%H:%M:%S+08:00")
            hit += 1
    if hit == 0 and "--force-any" in args:
        # 未指明 repo 时, S0 裁决: 将首个 green+pending 条目登记为该组件的语义参考
        for r in rows:
            if r.get("tier") == "green" and r.get("status") in (None, "pending", "candidate"):
                r["status"] = "used"
                r["used_by"] = name
                r["used_round"] = rnd or "?"
                r["used_at"] = time.strftime("%Y-%m-%dT%H:%M:%S+08:00")
                hit = 1
                break
    save(rows)
    print("marked =", hit, "rows for", name)

if __name__ == "__main__":
    main()
