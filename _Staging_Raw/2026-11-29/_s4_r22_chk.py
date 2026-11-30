# -*- coding: utf-8 -*-
"""S4 R22 出口赋值序列专查 + 新增 MAJOR 扫描（_bFault 无配对成因码 / 常量零引用 / 死变量）"""
import io, os, re, json

LIB = r"C:\Library"
T = ["DL_Algo/FB_DL_EnvelopeDemodWatch.st", "DL_Base/FB_DL_RestartAttemptLimiter.st",
     "DL_Algo/FB_DL_GearboxVibSignatureScan.st", "DL_Algo/FB_DL_DistillColumnStartupSeq.st",
     "DL_Motion/FB_DL_ElevatorDoorCycleSeq.st", "DL_Base/FB_DL_StartupSequenceGuard.st",
     "DL_Motion/FB_DL_DoorReopenLatch.st", "DL_Motion/FC_DL_CarZoneSpeedLimitCalc.st",
     "DL_Base/FB_DL_RetentiveParamChk.st", "DL_Base/FB_DL_PermitRevokeGuard.st",
     "DL_Algo/FC_DL_FenskeStageCalc.st"]


def strip_c(s):
    s = re.sub(r"\(\*.*?\*\)", "", s, flags=re.S)
    return re.sub(r"//[^\n]*", "", s)


rows = []
for rel in T:
    fp = os.path.join(LIB, rel)
    src = io.open(fp, encoding="utf-8", errors="replace").read()
    code = strip_c(src)
    lines = code.split("\n")
    name = os.path.basename(rel)[:-3]
    # 出参集合
    outs, cur = [], None
    for ln in lines:
        s = ln.strip()
        m = re.match(r"^(VAR(?:_INPUT|_OUTPUT|_IN_OUT|_TEMP|_STAT|_INST)?)\b", s, re.I)
        if m and not s.upper().startswith("END_VAR"):
            cur = m.group(1).upper(); continue
        if re.match(r"^END_VAR\b", s, re.I):
            cur = None; continue
        if cur == "VAR_OUTPUT" and ":" in s:
            for x in s.split(":")[0].split(","):
                x = x.strip()
                if re.match(r"^[A-Za-z_]\w*$", x):
                    outs.append(x)
    # 每个 IF/ELSIF/ELSE 分支内的出口赋值覆盖
    # 简化：按 IF..END_IF 块统计分支数与每分支对每个出参的赋值
    branch_gaps = []
    depth_stack = []
    blocks = []
    for i, ln in enumerate(lines, 1):
        s = ln.strip()
        if re.match(r"^IF\b", s, re.I):
            depth_stack.append({"line": i, "branches": [{"kind": "IF", "line": i, "lines": []}]})
            continue
        if depth_stack:
            if re.match(r"^(ELSIF|ELSE)\b", s, re.I):
                depth_stack[-1]["branches"].append(
                    {"kind": s.split()[0].upper(), "line": i, "lines": []})
                continue
            if re.match(r"^END_IF\b", s, re.I):
                b = depth_stack.pop()
                b["end"] = i
                blocks.append(b)
                if depth_stack:
                    depth_stack[-1]["branches"][-1]["lines"].append(ln)
                continue
            depth_stack[-1]["branches"][-1]["lines"].append(ln)
    for b in blocks:
        has_else = any(x["kind"] == "ELSE" for x in b["branches"])
        text_all = "\n".join(x for br in b["branches"] for x in br["lines"])
        # 只关心写出口的 IF 块
        written = [o for o in outs if re.search(r"\b%s\s*:=" % re.escape(o), text_all)]
        if not written:
            continue
        gaps = []
        for o in written:
            if not has_else:
                # 无 ELSE 且该块写出口 → 需前段预置安全值
                gaps.append(o)
                continue
            for br in b["branches"]:
                if br["kind"] == "ELSIF":
                    t = "\n".join(br["lines"])
                    if not re.search(r"\b%s\s*:=" % re.escape(o), t):
                        gaps.append("%s@%s L%d" % (o, br["kind"], br["line"]))
        branch_gaps.append({"if_line": b["line"], "end": b["end"], "has_else": has_else,
                            "outs_written": written, "gaps": gaps})
    hard_gaps = [g for g in branch_gaps if g["gaps"]]
    # _bFault 置位是否同块内有 uCause 赋值
    fault_lines = [i for i, ln in enumerate(lines, 1) if re.search(r"\b_bFault\s*:=\s*TRUE", ln)]
    fault_no_cause = []
    for fl in fault_lines:
        win = "\n".join(lines[max(0, fl - 4):fl + 4])
        if not re.search(r"\buCause\s*:=", win):
            fault_no_cause.append(fl)
    # 常量零引用（声明行 `NAME : TYPE := val;` 出现在 VAR 块）
    const_zero = []
    for i, ln in enumerate(lines, 1):
        m = re.match(r"^\s*([A-Z][A-Z0-9_]{2,})\s*:\s*(?:UINT|INT|REAL|LREAL|DINT|DWORD|UDINT|TIME|BOOL|BYTE|WORD)\s*:=\s*[^;]+;", ln)
        if m:
            refs = len(re.findall(r"\b%s\b" % re.escape(m.group(1)), code))
            if refs <= 1:
                const_zero.append((m.group(1), i, refs))
    # 只写不读的 BOOL 变量（死变量）
    dead = []
    for i, ln in enumerate(lines, 1):
        m = re.match(r"^\s*(_[A-Za-z]\w*)\s*:\s*BOOL", ln)
        if m:
            v = m.group(1)
            w = len(re.findall(r"\b%s\s*:=" % re.escape(v), code))
            r = len(re.findall(r"\b%s\b" % re.escape(v), code)) - w - 1
            if w >= 1 and r <= 0:
                dead.append((v, i, w, r))
    rows.append({"file": name, "outs": outs, "if_blocks_writing_outs": len(branch_gaps),
                 "blocks_with_gaps": hard_gaps, "fault_set_no_cause": fault_no_cause,
                 "const_zero_ref": const_zero, "dead_write_only": dead,
                 "ucause_assign_count": len(re.findall(r"\buCause\s*:=", code))})
print(json.dumps(rows, ensure_ascii=False, indent=1))
