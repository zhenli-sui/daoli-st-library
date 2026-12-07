# -*- coding: utf-8 -*-
"""R94 负向对照：把变异副本放到临时目录，验证 l2 闸能抓住。
绝不修改仓库正式文件。"""
import os, re, shutil, subprocess, sys, json

LIB = r"C:\Library"
TMP = r"C:\Library\_Staging_Raw\2026-11-25\_neg_tmp_R94"
RUSTY = os.path.join(LIB, "_tools", "rusty", "plc.exe")
STUB = os.path.join(LIB, "_tools", "rusty", "iec_std_stub.st")
IFACE = os.path.join(LIB, "_tools", "rusty", "_iface_stubs")
ALLT = os.path.join(IFACE, "_all_types.st")

def ifaces():
    out = [ALLT]
    if os.path.isdir(IFACE):
        out += [os.path.join(IFACE, f) for f in sorted(os.listdir(IFACE))
                if f.startswith("I_DL_") and f.endswith(".st")]
    return [p for p in out if os.path.exists(p)]

def check(path):
    cmd = [RUSTY, "--check", "--error-format", "clang", STUB] + ifaces() + [path]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=120,
                       encoding="utf-8", errors="ignore")
    out = (p.stdout or "") + (p.stderr or "")
    codes = re.findall(r"error\[(E\d+)\]", out)
    lines = re.findall(r":(\d+):\d+\{.*?error\[E\d+\]", out)
    return p.returncode, (codes[0] if codes else ""), (lines[0] if lines else ""), out

def drop_line(text, pattern, which=0):
    """删掉第 which 个匹配 pattern 的整行"""
    lines = text.split("\n")
    hits = [i for i, ln in enumerate(lines) if pattern in ln]
    if len(hits) <= which:
        return None
    del lines[hits[which]]
    return "\n".join(lines)

def mutate(text, kind):
    if kind == "del_end_if":
        return drop_line(text, "END_IF", 0)
    if kind == "del_end_fb":
        return drop_line(text, "END_FUNCTION_BLOCK", 0)
    if kind == "del_end_case":
        return drop_line(text, "END_CASE", 0)
    if kind == "del_end_var":
        return drop_line(text, "END_VAR", 3)
    if kind == "del_semicolon":
        # 找第一条「语句型」赋值行（不含 {标识符 : 类型} 声明序），删掉其中那一个分号。
        # 声明行形如 `x  : LREAL := 1.0;   // ...`，语句行形如 `x := expr;   // ...`
        decl = re.compile(r":\s*(LREAL|REAL|INT|DINT|UDINT|BOOL|TIME|WORD|BYTE|"
                          r"SINT|USINT|UINT|TOD|DATE)\b")
        L = text.split("\n")
        for i, ln in enumerate(L):
            if ln.strip().startswith("//") or ":=" not in ln:
                continue
            pre = ln.split(":=")[0]
            if decl.search(pre):
                continue
            # 只动 `//` 之前那段的最后一个分号
            cmt = ln.find("//")
            head = ln if cmt < 0 else ln[:cmt]
            if ";" not in head:
                continue
            k = head.rindex(";")
            L[i] = ln[:k] + ln[k + 1:]
            return "\n".join(L)
        return None
    if kind == "bad_convert":
        # 把 a := X_TO_Y(expr); 改成多给一个参数 → 形参/元数错
        m = re.search(r"(\b[A-Z]+_TO_[A-Z]+\()", text)
        if not m:
            return None
        i = m.end()
        return text[:i] + "1, 1, " + text[i:]
    return None

CASES = [
    ("DL_Process/FC_DL_ReExtractionFactorCalc.st", "del_end_if",        "删 END_IF"),
    ("DL_Process/FB_DL_ReMixerSettlerSeq.st",      "del_end_fb",        "删 END_FUNCTION_BLOCK"),
    ("DL_Process/FC_DL_CathodeLiExcessCalc.st",    "del_semicolon",     "删分号"),
    ("DL_Motion/FC_DL_WebGuideOffsetCalc.st",      "del_end_case",      "删 END_CASE"),
    ("DL_Process/FB_DL_CathodeKilnZoneSeq.st",     "bad_convert",       "改构造函数式转换"),
    ("DL_Base/FC_DL_PipeInsulationLossCalc.st",    "del_end_var",       "删 END_VAR"),
    ("DL_Base/FB_DL_HeatTraceCtrlSeq.st",          "del_end_fb",        "删 END_FUNCTION_BLOCK"),
]

if os.path.isdir(TMP):
    shutil.rmtree(TMP)
os.makedirs(TMP)

rows = []
for rel, kind, label in CASES:
    src = os.path.join(LIB, rel.replace("/", os.sep))
    base = os.path.basename(src)
    dst = os.path.join(TMP, base)
    shutil.copy2(src, dst)
    text = open(dst, encoding="utf-8").read()
    mut = mutate(text, kind)
    if mut is None or mut == text:
        rows.append({"file": base, "mut": label, "applied": False,
                     "caught": None, "rc": None, "code": "", "line": ""})
        continue
    open(dst, "w", encoding="utf-8").write(mut)
    # 基线：原文件应 PASS
    rc0, _, _, _ = check(src)
    rc, code, line, out = check(dst)
    rows.append({"file": base, "mut": label, "applied": True,
                 "baseline_rc": rc0, "caught": rc != 0, "rc": rc,
                 "code": code, "line": line})

print("%-38s %-24s %-8s %-6s %-6s %s" % ("file", "mutation", "baseline", "rc", "caught", "code@line"))
for r in rows:
    print("%-38s %-24s %-8s %-6s %-6s %s" % (
        r["file"], r["mut"], r.get("baseline_rc", "-"), r["rc"],
        "YES" if r["caught"] else "no", "%s@%s" % (r["code"], r["line"])))

hit = sum(1 for r in rows if r["caught"] is True)
tot = sum(1 for r in rows if r["applied"])
print("\n负向对照: 变异生效 %d/%d, 闸命中 %d/%d" % (tot, len(rows), hit, len(rows)))
json.dump(rows, open(os.path.join(TMP, "_neg_result.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
