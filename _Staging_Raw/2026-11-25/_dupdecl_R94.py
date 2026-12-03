#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R94-refix: 同标识符跨 VAR 段重复声明静态扫描。

口径:
  - 逐行扫描，遇 `VAR` / `VAR_INPUT` / `VAR_OUTPUT` / `VAR_IN_OUT` /
    `VAR_TEMP` / `VAR CONSTANT` / `VAR_EXTERNAL` / `VAR_GLOBAL` 进入段，
    遇 `END_VAR` 退出段。
  - 段内 `^\s*(name)\s*:` 视为声明（排除赋值语句 `:=`、排除注释行）。
  - 注释先剥离: 块注释 (* *) 跨行状态机 + 行注释 // 到行尾。
  - 同一标识符在**两个不同段**各声明一次 → DUP_CROSS_SECTION（BLOCK 级）
  - 同一标识符在**同一段**出现两次 → DUP_SAME_SECTION（也报）
"""
import json
import os
import re
import sys

LIB = r"C:\Library"
SEC_OPEN = re.compile(r"^\s*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR\s+CONSTANT|"
                      r"VAR_EXTERNAL|VAR_GLOBAL|VAR)\b", re.I)
DECL = re.compile(r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(?:[^=]|$)")


def strip_comments(lines):
    out, in_block = [], False
    for ln in lines:
        buf, i = [], 0
        while i < len(ln):
            if in_block:
                j = ln.find("*)", i)
                if j < 0:
                    i = len(ln)
                else:
                    in_block = False
                    i = j + 2
            else:
                j = ln.find("(*", i)
                k = ln.find("//", i)
                if j < 0 and k < 0:
                    buf.append(ln[i:])
                    i = len(ln)
                elif k >= 0 and (j < 0 or k < j):
                    buf.append(ln[i:k])
                    i = len(ln)
                else:
                    buf.append(ln[i:j])
                    in_block = True
                    i = j + 2
        out.append("".join(buf))
    return out


def scan(path):
    with open(path, encoding="utf-8", errors="ignore") as f:
        raw = f.read().splitlines()
    lines = strip_comments(raw)
    sec = None
    decls = {}          # name -> [(section, lineno, raw_line)]
    for no, ln in enumerate(lines, 1):
        s = ln.strip()
        if not s:
            continue
        if re.match(r"^END_VAR\b", s, re.I):
            sec = None
            continue
        m = SEC_OPEN.match(ln)
        if m and not re.search(r":", s.split("//")[0][:m.end() + 2]):
            sec = re.sub(r"\s+", " ", m.group(1).upper())
            continue
        if sec is None:
            continue
        d = DECL.match(ln)
        if d:
            decls.setdefault(d.group(1), []).append((sec, no, raw[no - 1].strip()))
    issues = []
    for name, hits in decls.items():
        secs = {h[0] for h in hits}
        if len(hits) > 1:
            kind = "DUP_CROSS_SECTION" if len(secs) > 1 else "DUP_SAME_SECTION"
            issues.append({"name": name, "kind": kind,
                           "hits": [{"section": h[0], "line": h[1], "decl": h[2]} for h in hits]})
    return issues, sum(len(v) for v in decls.values())


def main():
    targets = json.load(open(sys.argv[1], encoding="utf-8")) if len(sys.argv) > 1 else []
    files = []
    for t in targets:
        if isinstance(t, dict):
            p = os.path.join(LIB, t.get("category", ""), t["name"] + ".st")
        else:
            p = t
        if os.path.exists(p):
            files.append(p)
        else:
            print("MISSING", p)
    bad, total_decl, clean = [], 0, 0
    for p in files:
        issues, n = scan(p)
        total_decl += n
        if issues:
            bad.append({"file": p, "issues": issues})
        else:
            clean += 1
    print("files=%d decls=%d clean=%d with_dup=%d" % (len(files), total_decl, clean, len(bad)))
    for b in bad:
        for i in b["issues"]:
            print("DUP %-46s %-24s %s" % (os.path.basename(b["file"]), i["name"], i["kind"]),
                  [(h["section"], h["line"]) for h in i["hits"]])
    out = {"files_scanned": len(files), "decls_total": total_decl, "clean": clean,
           "with_dup": len(bad), "detail": bad}
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        print("written", sys.argv[2])
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
