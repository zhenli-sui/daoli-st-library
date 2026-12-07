# -*- coding: utf-8 -*-
"""S4 加扫：未声明符号扫描（不是 dl_gate 原生结论）

dl_gate.py 的 F_DECL 硬判只覆盖 `_x` / `rtX` 前缀（见 dl_gate.py L290-293），
cNone / cNonFin / cDom / xFinAll / xMidFin 这类项目命名（c/X 开头）在默认口径下
既不入 BLOCK 也不入 MAJOR（strict_decl 的 local_pat 也不含 c/x 开头）。
本脚本用同一 tokenizer 做全项目命名口径的声明/引用交叉核对，结论单独标注「S4 加扫」。
"""
import io, os, re, sys, json

sys.path.insert(0, r"C:\Library\_tools")
import dl_gate as G

TYPEISH = set(G.KEYWORDS) | set(G.STD_FUNCS)
EXTRA_FUNCS = set("""SEL MAX MIN LIMIT MUX ABS SQRT EXPT MOD SHL SHR ROL ROR TRUNC ROUND
TON TOF TP R_TRIG F_TRIG CTU CTD RS SR SEMA DINT_TO_REAL REAL_TO_DINT INT_TO_LREAL
LREAL_TO_INT UINT_TO_REAL REAL_TO_UINT DWORD_TO_REAL""".split())
# FB 具名形参（TON/R_TRIG 的 IN/PT/CLK/Q/ET 等）—— 非声明符号，属标准件字段
FORMALS = set("""IN PT Q ET CLK D Q1 SET1 RESET R1 S CNT PV CV CD M RST LD""".split())
SKIP_NAMES = {"E_DL", "FB_DL", "FC_DL", "I_DL", "ST_DL"}


def declared_and_used(src):
    code = G.strip_comments_keep_lines(src)
    toks = G.strip_and_tokenize(src)[0]
    lines_code = code.split("\n")

    declared, in_var = set(), False
    buf = []
    decl_re = re.compile(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*(?::=|:)\s*(.+?)\s*;\s*$", re.S)
    enum_members = set()
    var_lines = set()
    for idx, ln in enumerate(lines_code, 1):
        up = ln.strip().upper()
        if re.match(r"^VAR(_INPUT|_OUTPUT|_IN_OUT|_GLOBAL|_TEMP|_STAT|_INST|_EXTERNAL)?\b", up):
            in_var, buf = True, []
            continue
        if up.startswith("END_VAR"):
            in_var = False
            continue
        if not in_var:
            continue
        if not ln.strip():
            continue
        buf.append((idx, ln))
        var_lines.add(idx)
        joined = " ".join(x[1] for x in buf).strip()
        if not joined.endswith(";"):
            continue
        m = decl_re.match(joined)
        buf = []
        if not m:
            continue
        for nm in [x.strip() for x in m.group(1).split(",")]:
            declared.add(nm)
        typ = m.group(2).strip()
        if typ.startswith("("):
            for item in typ.strip("()").split(","):
                if item.strip():
                    enum_members.add(item.strip().split(":=")[0].split(":")[0].strip())

    # 结构性名称：FUNCTION/END 名、TYPE 名、METHOD 名、FB 名
    for m in re.finditer(r"\b(?:FUNCTION_BLOCK|FUNCTION|PROGRAM|TYPE|STRUCT|INTERFACE)\s+([A-Za-z_]\w*)", code):
        declared.add(m.group(1))
    # METHOD 带访问修饰符：METHOD PUBLIC ResetDiag : BOOL
    for m in re.finditer(r"\bMETHOD\s+(?:(?:PUBLIC|PRIVATE|PROTECTED|INTERNAL|FINAL|ABSTRACT|OVERRIDE)\s+)*"
                         r"([A-Za-z_]\w*)", code):
        declared.add(m.group(1))
    # TYPE ... END_TYPE 内的枚举成员（eR97Xxx := 0 之类，不在 VAR 段内）
    for blk in re.finditer(r"\bTYPE\b(.*?)\bEND_TYPE\b", code, re.S):
        for m in re.finditer(r":\s*\(([^)]*)\)", blk.group(1), re.S):
            for item in m.group(1).split(","):
                if item.strip():
                    enum_members.add(item.strip().split(":=")[0].split(":")[0].strip())
    declared_upper = {d.upper() for d in declared} | {e.upper() for e in enum_members}

    used = {}
    prev = None
    for t in toks:
        if t.kind != "id":
            prev = t
            continue
        if prev is not None and prev.kind == "op" and prev.val in (".", "#", "^"):
            prev = t
            continue  # 成员访问 / 进制 / 指针解引用
        v = t.val
        prev = t
        if v.upper() in TYPEISH or v.upper() in EXTRA_FUNCS or v in SKIP_NAMES or v.upper() in FORMALS:
            continue
        if t.line in var_lines:
            continue
        if re.match(r"^(BOOL|BYTE|WORD|DWORD|LWORD|SINT|INT|DINT|LINT|USINT|UINT|UDINT|ULINT|REAL|LREAL|TIME|DATE|TOD|DT|STRING|WSTRING)$", v, re.I):
            continue
        if v.upper() in declared_upper:
            continue
        used.setdefault(v, t.line)
    return declared, enum_members, used


def scan(path):
    src = io.open(path, encoding="utf-8", errors="replace").read()
    declared, enums, used = declared_and_used(src)
    miss = [{"sym": k, "line": v} for k, v in sorted(used.items(), key=lambda kv: kv[1])]
    return {"file": os.path.basename(path), "declared": len(declared), "missing": miss}


if __name__ == "__main__":
    out = []
    for p in sys.argv[1:]:
        out.append(scan(p))
    for r in out:
        flag = "MISS" if r["missing"] else "OK  "
        print("%s %-42s decl=%-3d miss=%d %s" % (
            flag, r["file"], r["declared"], len(r["missing"]),
            ",".join("%s@%d" % (m["sym"], m["line"]) for m in r["missing"][:8])))
    json.dump(out, io.open(sys.argv[0] + ".json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
