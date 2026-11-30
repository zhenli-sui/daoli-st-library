# -*- coding: utf-8 -*-
"""R97 缺陷扫描（自检口径）：usage-without-declaration for 5 template identifiers.

口径与 dl_gate.py / r19_gate.py 一致：
  - 先剥注释（(* *) 嵌套 + //），保留行号
  - VAR 段：行首 VAR / VAR CONSTANT / VAR_INPUT ... 到对应 END_VAR
  - "使用" = 去注释后函数体（最后一个 END_VAR 之后）出现的标识符
  - "声明" = 任一 VAR 段内 名字 : 类型 的名字
"""
import io, json, os, re, sys

NAMES_CONST = ["cNone", "cNonFin", "cDom"]
NAMES_BOOL = ["xFinAll", "xMidFin"]


def strip_comments(src):
    out, i, n, depth = [], 0, len(src), 0
    while i < n:
        if depth == 0 and src.startswith("(*", i):
            depth = 1; out.append("  "); i += 2; continue
        if depth == 0 and src.startswith("//", i):
            j = src.find("\n", i)
            if j < 0:
                out.append(" " * (n - i)); break
            out.append(" " * (j - i)); i = j; continue
        if depth > 0 and src.startswith("*)", i):
            depth = 0; out.append("  "); i += 2; continue
        ch = src[i]
        out.append(" " if (depth > 0 and ch != "\n") else ch)
        i += 1
    return "".join(out)


VAR_OPEN = re.compile(r"(?im)^[ \t]*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_GLOBAL|VAR_TEMP|VAR_STAT|VAR_INST|VAR)\b([^\n]*)")


def blocks(code):
    """[(kind, hdr_line, endvar_line, body_start_line, body_end_line, is_constant)] 1-based 行号"""
    res = []
    lines = code.split("\n")
    i = 0
    while i < len(lines):
        m = VAR_OPEN.match(lines[i])
        if not m:
            i += 1; continue
        kind = m.group(1).upper()
        is_const = kind == "VAR" and re.match(r"(?i)^[ \t]*VAR[ \t]+(CONSTANT|RETAIN[ \t]+CONSTANT)\b", lines[i]) is not None
        j = i + 1
        while j < len(lines) and not re.match(r"(?im)^[ \t]*END_VAR\b", lines[j]):
            j += 1
        res.append((kind, i + 1, j + 1, i + 2, j, is_const))
        i = j + 1
    return res


DECL = re.compile(r"(?m)^[ \t]*([A-Za-z_]\w*)\s*(?:AT\s+%\S+\s*)?:")


def analyze(path):
    src = io.open(path, encoding="utf-8", errors="replace").read()
    code = strip_comments(src)
    lines = code.split("\n")
    bs = blocks(code)
    declared = set()
    per_block = []
    for kind, hl, el, bs_, be, is_const in bs:
        names = []
        for k in range(bs_ - 1, be):
            m = DECL.match(lines[k])
            if m:
                names.append(m.group(1))
        declared |= set(names)
        per_block.append({"kind": kind, "const": is_const, "hdr": hl, "endvar": el, "names": names})
    body_start = (bs[-1][2] if bs else 0)
    body = "\n".join(lines[body_start:])
    used = {}
    for nm in NAMES_CONST + NAMES_BOOL:
        c = len(re.findall(r"\b%s\b" % re.escape(nm), body))
        if c:
            used[nm] = c
    missing = sorted([n for n in used if n not in declared], key=(NAMES_CONST + NAMES_BOOL).index)
    pou = "FB" if re.search(r"(?im)^[ \t]*FUNCTION_BLOCK\b", code) else (
        "FC" if re.search(r"(?im)^[ \t]*FUNCTION\s+(?!BLOCK)\w+", code) else "?")
    return {"file": os.path.basename(path), "path": path, "pou": pou, "used": used,
            "declared_5": [n for n in NAMES_CONST + NAMES_BOOL if n in declared],
            "missing": missing, "blocks": per_block}


def main():
    files = sys.argv[1:]
    if len(files) == 1 and files[0].endswith(".txt"):
        files = [l.strip() for l in io.open(files[0], encoding="utf-8") if l.strip()]
    rows = [analyze(f) for f in files]
    for r in rows:
        print("%-42s %-3s used=%-34s missing=%s" % (
            r["file"], r["pou"],
            ",".join("%s:%d" % (k, v) for k, v in r["used"].items()),
            ",".join(r["missing"]) or "-"))
    tot = sum(1 for r in rows for _ in r["missing"])
    print("\nFILES=%d | usage-without-decl TOTAL=%d | 命中件=%d" %
          (len(rows), tot, sum(1 for r in rows if r["missing"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
