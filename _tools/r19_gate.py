# -*- coding: utf-8 -*-
"""r19_gate.py — 出口闸确定性机检（R14 / R19~R22 等）预筛器

存在理由：近 3 轮 S4+S5+S6 抓到的缺陷里，**100% 是 R19~R22 出口类，0 处语法/编译错**，
其中 62% 的质量工时耗在这类可机械识别的模式上。把这类检查从「AI 逐件读」改成「脚本逐行扫」，
可把每轮 11 分钟的返修闭环压到秒级，并把隔离件（每轮 2 件 ≈ 5% 产出损失）降到接近 0。

这不是 S4 裁决的替代品（R4 仍须 S4 正式跑 l2_check --no-cache），而是 S3 交付后、S4 之前的
**确定性预筛**：脚本报 BLOCK/MAJOR 的件直接交 S6，不用等 S5 读完全部。

用法：
  python r19_gate.py <file.st> [more.st ...]
  python r19_gate.py --batch-dir DL_Motion
  python r19_gate.py --batch-dir DL_Base --json out.json
  python r19_gate.py --list-rules

检查项（编号可追溯到指令里的红线）：
  B1 R14_PROPERTY        FB/FC 内出现 PROPERTY（RuSTy 完全不支持）
  B2 R509_DOWNTO         FOR..DOWNTO（E007）
  B3 STRUCT_UNCLOSED     VAR / TYPE / FUNCTION / FUNCTION_BLOCK 缺对应终结符
  B4 COMMENT_UNBALANCED  注释定界符不配平（含全角括号误用）
  B5 R11_NO_SEMI         VAR 区内声明行缺分号
  B6 R1_GVL              GVL / VAR_EXTERNAL
  B7 R2_PHYSADDR         %I / %Q / %M 物理地址
  M1 R19_NF_UNGUARDED    有 REAL/LREAL 入参但未做 (x<>x) OR ((x-x)<>0.0) 双判
  M2 R19_EXIT_FROZEN     存在非有限闸，但故障分支未改写任何实值出口（只置标志位）
  M3 R19_EXIT_MISS       REAL/LREAL 出口从未在故障分支被赋值
  M4 R20_LATCH_NO_CLEAR  锁存/快照量在复位/撤使能分支未清零
  M5 R21_NO_SAFE_INIT    保持量无显式初值（上电 0.0 可能被当有效指令）
  M6 R7_TIMER_IN_IF      TON / R_TRIG 实例在 IF 分支内被调用
  M7 R6_CASE_NO_ELSE     CASE 缺 ELSE 兜底
  M8 R17_REAL_INDEX      数组下标直接用 REAL/LREAL（E059）
  M9 R4_DIV_UNGUARDED    除法前无可识别的非零判据（启发式，仅提示）
  m1 R5_NO_BILINGUAL     VAR_INPUT/OUTPUT 变量注释缺英文（启发式）
"""
import argparse, io, json, os, re, sys

# ───────────────────────── 词法辅助 ─────────────────────────
def strip_comments(src):
    """去掉 (* *) 与 // 注释，保留行号（用空格填充），供结构化匹配使用。"""
    out = []
    depth = 0
    i = 0
    n = len(src)
    while i < n:
        if depth == 0 and src.startswith("(*", i):
            depth = 1
            out.append("  ")
            i += 2
            continue
        if depth == 0 and src.startswith("//", i):
            j = src.find("\n", i)
            if j < 0:
                out.append(" " * (n - i))
                break
            out.append(" " * (j - i))
            i = j
            continue
        if depth > 0 and src.startswith("*)", i):
            depth = 0
            out.append("  ")
            i += 2
            continue
        ch = src[i]
        if depth > 0 and ch != "\n":
            out.append(" ")
        else:
            out.append(ch)
        i += 1
    return "".join(out)


def line_of(text, pos):
    return text.count("\n", 0, pos) + 1


def var_blocks(code):
    """返回 [(kind, start_pos, end_pos, body)]，kind ∈ VAR/VAR_INPUT/VAR_OUTPUT/VAR_TEMP/VAR_IN_OUT。"""
    blocks = []
    for m in re.finditer(r"(?im)^[ \t]*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR)\b([^\n]*)\n", code):
        kind = m.group(1).upper()
        rest = m.group(2)
        end = re.compile(r"(?im)^[ \t]*END_VAR\b").search(code, m.end())
        if not end:
            blocks.append((kind, m.start(), len(code), code[m.end():]))
        else:
            blocks.append((kind, m.start(), end.start(), code[m.end():end.start()]))
    return blocks


DECL_RE = re.compile(r"(?m)^[ \t]*([A-Za-z_]\w*)\s*(?:AT\s+%\S+\s*)?:\s*([^;:=]+?)\s*(?::=\s*([^;]+))?;")


def decls(code):
    """解析声明：返回 [{name,type,init,line,kind}]"""
    out = []
    for kind, s, e, body in var_blocks(code):
        for m in DECL_RE.finditer(body):
            out.append({
                "name": m.group(1), "type": m.group(2).strip(),
                "init": (m.group(3) or "").strip(), "kind": kind,
                "line": line_of(code, s + m.start()),
            })
    return out


REAL_T = re.compile(r"\b(REAL|LREAL)\b", re.I)


# ───────────────────────── 检查项 ─────────────────────────
def check(path):
    src = io.open(path, encoding="utf-8", errors="replace").read()
    code = strip_comments(src)
    low = code.lower()
    iss = []

    def add(level, code_, line, detail):
        iss.append({"level": level, "code": code_, "line": line, "detail": detail})

    # B1 PROPERTY
    for m in re.finditer(r"(?im)^[ \t]*PROPERTY\b", code):
        add("BLOCK", "R14_PROPERTY", line_of(code, m.start()),
            "FB/FC 内出现 PROPERTY：RuSTy 不支持（补 END_PROPERTY 仍 E007），须改 VAR_OUTPUT 或 METHOD")

    # B2 DOWNTO
    for m in re.finditer(r"(?i)\bFOR\b[^\n]*\bDOWNTO\b", code):
        add("BLOCK", "R509_DOWNTO", line_of(code, m.start()),
            "FOR..DOWNTO 不被 RuSTy 支持（E007），改镜像升序 FOR nJ:=0 TO n-1 DO nIdx:=n-1-nJ;")

    # B3 结构收尾
    pairs = [("FUNCTION_BLOCK", "END_FUNCTION_BLOCK"), ("FUNCTION", "END_FUNCTION"),
             ("INTERFACE", "END_INTERFACE"), ("TYPE", "END_TYPE"),
             ("METHOD", "END_METHOD"), ("CASE", "END_CASE"),
             ("IF", "END_IF"), ("FOR", "END_FOR"), ("WHILE", "END_WHILE"),
             ("REPEAT", "END_REPEAT")]
    for opener, closer in pairs:
        if opener == "FUNCTION":
            n_open = len(re.findall(r"(?im)^[ \t]*FUNCTION\s+(?!BLOCK)\w+", code))
        elif opener == "IF":
            n_open = len(re.findall(r"(?i)\bIF\b(?!\s*\()", code))
            n_open = len(re.findall(r"(?i)(?<!END_)\bIF\b", code))
        elif opener == "FOR":
            n_open = len(re.findall(r"(?i)(?<!END_)\bFOR\b", code))
        elif opener == "CASE":
            n_open = len(re.findall(r"(?i)(?<!END_)\bCASE\b", code))
        elif opener == "TYPE":
            n_open = len(re.findall(r"(?im)^[ \t]*TYPE\b", code))
        else:
            n_open = len(re.findall(r"(?im)^[ \t]*%s\b" % opener, code))
        n_close = len(re.findall(r"(?i)\b%s\b" % closer, code))
        if n_open > n_close:
            add("BLOCK", "STRUCT_UNCLOSED", 0,
                "%s=%d 但 %s=%d，缺 %d 个终结符" % (opener, n_open, closer, n_close, n_open - n_close))
        elif n_close > n_open:
            add("BLOCK", "STRUCT_UNCLOSED", 0, "%s 多于 %s（%d vs %d）" % (closer, opener, n_close, n_open))

    # VAR 区收尾
    n_var = len(re.findall(r"(?im)^[ \t]*VAR(_INPUT|_OUTPUT|_IN_OUT|_TEMP|_STAT)?\b", code))
    n_endvar = len(re.findall(r"(?im)^[ \t]*END_VAR\b", code))
    if n_var > n_endvar:
        add("BLOCK", "STRUCT_UNCLOSED", 0, "VAR 区 %d 个但 END_VAR 仅 %d 个" % (n_var, n_endvar))

    # B4 注释配平（对原文查）
    n_open_c = src.count("(*")
    n_close_c = src.count("*)")
    if n_open_c != n_close_c:
        # 定位第一个不配平处
        depth, ln = 0, 1
        i = 0
        while i < len(src):
            if src.startswith("(*", i):
                depth += 1
                i += 2
                continue
            if src.startswith("*)", i):
                depth -= 1
                if depth < 0:
                    add("BLOCK", "COMMENT_UNBALANCED", line_of(src, i), "多余的 *) 无对应 (*")
                    depth = 0
                i += 2
                continue
            if src[i] == "\n":
                ln += 1
            i += 1
        if depth > 0:
            # 定位最后一个未闭合的 (* —— 这里的典型病因是「全角 ） 被误当 *) 收尾」
            opens = [m.start() for m in re.finditer(r"\(\*", src)]
            last_open = opens[-1] if opens else 0
            ln_open = line_of(src, last_open)
            tail = src[last_open:last_open + 400]
            hint = "；该注释内含全角括号，疑把全角 ） 误当 *) 收尾" if re.search(r"[（）]", tail) else ""
            add("BLOCK", "COMMENT_UNBALANCED", ln_open,
                "(* 比 *) 多 %d 个 → 后半文件被吞进注释（E007 高发）。未闭合注释始于 L%d%s"
                % (depth, ln_open, hint))

    # B5 VAR 声明缺分号（逐行：行内有冒号但行尾无 ; 且下一行不是续行）
    for kind, s, e, body in var_blocks(code):
        base = line_of(code, s)
        for k, ln in enumerate(body.split("\n")):
            t = ln.strip()
            if not t or t.startswith("//") or ":" not in t:
                continue
            if t.endswith(";") or t.endswith(":") or t.endswith(","):
                continue
            # 多行声明（下一行以 ; 结尾）放过由 DECL_RE 覆盖
            add("MINOR", "R11_NO_SEMI", base + k, "声明行疑缺分号：%s" % t[:60])

    # B6/B7
    if re.search(r"(?i)\bGVL\b|\bVAR_EXTERNAL\b", code):
        m = re.search(r"(?i)\bGVL\b|\bVAR_EXTERNAL\b", code)
        add("BLOCK", "R1_GVL", line_of(code, m.start()), "出现 GVL / VAR_EXTERNAL")
    for m in re.finditer(r"%[IQM][XBWD]?[\d.]+", code):
        add("BLOCK", "R2_PHYSADDR", line_of(code, m.start()), "出现物理地址 %s" % m.group(0))

    # ── 声明分类 ──
    ds = decls(code)
    ins_real = [d for d in ds if d["kind"] == "VAR_INPUT" and REAL_T.search(d["type"])]
    outs_real = [d for d in ds if d["kind"] == "VAR_OUTPUT" and REAL_T.search(d["type"])]
    # 只认 "_" 前缀的锁存/快照量（本库约定）；不用 r/f 前缀，否则把普通内部量全部误报
    held = [d for d in ds if d["kind"] == "VAR" and d["name"].startswith("_")]

    # M1 非有限双判覆盖
    # 本库存在两种等价写法，必须都认（只认反写会漏检半数以上）：
    #   反写：IF (x <> x) OR ((x - x) <> 0.0) THEN   —— 直接进故障分支
    #   正写：xFinAll := (x = x) AND ((x - x) = 0.0) —— 再 IF NOT xFinAll
    guarded = set()
    for pat in (r"\(\s*([A-Za-z_]\w*)\s*<>\s*\1\s*\)",
                r"\(\s*([A-Za-z_]\w*)\s*-\s*\1\s*\)\s*(?:<>|!=)\s*0",
                r"\(\s*([A-Za-z_]\w*)\s*=\s*\1\s*\)",
                r"\(\s*([A-Za-z_]\w*)\s*-\s*\1\s*\)\s*=\s*0"):
        for m in re.finditer(pat, code):
            guarded.add(m.group(1))
    # 布尔合成量也算：xFinAll 由上述逐项判据合成，IF NOT xFinAll 等价于已闸
    fin_flags = set(re.findall(r"(?im)^[ \t]*([A-Za-z_]\w*)\s*:=\s*\(?\s*[A-Za-z_]\w*\s*=\s*[A-Za-z_]\w*\s*\)", code))
    has_nf_gate = bool(guarded)
    # 逐入参再核一次：出现在任何含 (x = x) / (x <> x) 的行即视为已闸
    g_lines = [ln for ln in code.split("\n") if re.search(r"\(\s*\w+\s*(=|<>)\s*\w+\s*\)", ln)]
    g_join = "\n".join(g_lines)
    def feeds_computation(name):
        """只要入参在声明之外被真正读取过就要判：既可能是实值计算，也可能是
        比较判据（比较算错会驱动 BOOL 出口，同样是出口缺陷，不能放过）。"""
        decl_only = re.compile(r"(?m)^[ \t]*%s\s*:" % re.escape(name))
        body_lines = [ln for ln in code.split("\n") if name in ln and not decl_only.search(ln)]
        return bool(body_lines)

    unguarded = [d for d in ins_real
                 if d["name"] not in guarded
                 and not re.search(r"\b%s\b\s*(=|<>)\s*\b%s\b" % (re.escape(d["name"]), re.escape(d["name"])), g_join)
                 and feeds_computation(d["name"])]
    for d in unguarded:
        add("MAJOR", "R19_NF_UNGUARDED", d["line"],
            "REAL/LREAL 入参 %s 未做非有限双判 (x<>x) OR ((x-x)<>0.0)" % d["name"])

    # 中间量也常漏：本拍中间量的典型来源是 VAR_TEMP / VAR 的 REAL
    mid_real = [d for d in ds if d["kind"] in ("VAR_TEMP", "VAR") and REAL_T.search(d["type"])
                and d["name"].startswith("_")]
    mid_unguarded = [d for d in mid_real if d["name"] not in guarded and
                     re.search(r"%s\s*:=" % re.escape(d["name"]), code) and
                     not re.search(r"%s\s*:=\s*[A-Z_]*\(?" % re.escape(d["name"]), code)]
    # 只报真正参与输出计算的中间量（出现在 := 右侧且被出口引用）
    if outs_real:
        out_names = {o["name"] for o in outs_real}
        for d in mid_unguarded:
            used_in_out = any(re.search(r"%s\s*:=[^;\n]*\b%s\b" % (re.escape(o), re.escape(d["name"])), code)
                              for o in out_names)
            if used_in_out:
                add("MAJOR", "R19_NF_UNGUARDED", d["line"],
                    "中间量 %s 参与出口计算但未做非有限闸（R19 三集合：入参∪中间量∪出口）" % d["name"])

    # M2/M3 故障分支是否改写实值出口
    fault_bodies = []
    for m in re.finditer(r"(?is)\bIF\b([\s\S]{0,400}?)\bTHEN\b(.*?)(?:\bEND_IF\b)", code):
        cond, body = m.group(1), m.group(2)
        if re.search(r"<>\s*\w+\s*\)|\)\s*<>\s*0", cond):
            fault_bodies.append(body)
    # 也认 bFault / bErr / NOT xFin* 命名的故障分支
    for m in re.finditer(r"(?is)\bIF\b([\s\S]{0,400}?)\bTHEN\b(.*?)(?:\bEND_IF\b)", code):
        cond, body = m.group(1), m.group(2)
        if re.search(r"(?i)\b(bFault|bErr\w*|bFail\w*|bBad\w*|bInvalid|bCfgBad)\b", cond) \
           or re.search(r"(?i)\bNOT\s*\(?\s*\w*(Fin|Valid|Ok|OK)\w*", cond):
            fault_bodies.append(body)
    # 语义最强的一条：凡是体内把故障码写成非零常量的 IF 分支，一律视为故障分支
    for m in re.finditer(r"(?is)\bIF\b([\s\S]{0,400}?)\bTHEN\b(.*?)(?:\bEND_IF\b)", code):
        body = m.group(2)
        if re.search(r"(?i)\b(nFaultCode|nErrId|uErrId|uErrorId|nErrCode)\s*:=\s*(?!0\b)[A-Za-z0-9_]+", body):
            fault_bodies.append(body)
    fault_txt = "\n".join(fault_bodies)

    # 本库的主流安全范式是「段1 出口预置安全缺省 → 段2/3 故障早退 RETURN」，
    # 这种写法下故障分支不需要重写出口，属正确实现，不能报缺陷。
    early_return = bool(re.search(r"(?i)\bRETURN\b", fault_txt))
    first_guard_pos = None
    for m in re.finditer(r"(?is)\bIF\b([\s\S]{0,400}?)\bTHEN\b", code):
        if re.search(r"<>\s*\w+\s*\)|\)\s*<>\s*0", m.group(1)) or \
           re.search(r"(?i)\bNOT\s*\(?\s*\w*(Fin|Valid)\w*", m.group(1)):
            first_guard_pos = m.start()
            break

    def pre_initialised(name):
        """在第一个非有限闸之前是否已有无条件赋值（即已预置安全缺省）"""
        if first_guard_pos is None:
            return False
        return bool(re.search(r"\b%s\s*:=" % re.escape(name), code[:first_guard_pos]))

    if outs_real and has_nf_gate:
        touched = [o for o in outs_real if re.search(r"\b%s\s*:=" % re.escape(o["name"]), fault_txt)]
        unsafe = []
        for o in outs_real:
            if o["name"] in [t["name"] for t in touched]:
                continue
            if early_return and pre_initialised(o["name"]):
                continue
            unsafe.append(o)
        if unsafe and not touched and not (early_return and all(pre_initialised(o["name"]) for o in outs_real)):
            add("MAJOR", "R19_EXIT_FROZEN", unsafe[0]["line"],
                "有非有限闸但故障分支未改写实值出口、且闸前无安全预置（NaN/Inf 会直穿）：%s"
                % ", ".join(o["name"] for o in unsafe[:4]))
        elif unsafe:
            for o in unsafe:
                add("MINOR", "R19_EXIT_MISS", o["line"],
                    "实值出口 %s 故障分支未赋值、闸前也无预置（需人工确认）" % o["name"])

    is_fb = bool(re.search(r"(?im)^[ \t]*FUNCTION_BLOCK\b", code))
    if not is_fb:
        held = []          # FC 无实例内存，VAR 区即临时量，R20/R21 不适用

    # M4 锁存量清零
    if held:
        reset_zone = "\n".join(re.findall(
            r"(?is)\bIF\b[^\n]*(?:\bNOT\s+bEnable\b|\bbReset\b|\beIdle\b|\bbEnable\s*=\s*FALSE)[^\n]*\bTHEN\b(.*?)\bEND_IF\b", code))
        if reset_zone:
            for d in held:
                if not re.search(r"\b%s\s*:=" % re.escape(d["name"]), reset_zone):
                    add("MINOR", "R20_LATCH_NO_CLEAR", d["line"],
                        "锁存量 %s 在复位/撤使能分支未见清零（跨拍陈值风险）" % d["name"])

    # M5 安全初值
    no_init = [d for d in held if not d["init"]]
    for d in no_init[:4]:
        add("MAJOR", "R21_NO_SAFE_INIT", d["line"],
            "保持量 %s 无显式初值（上电 0.0 可能被当有效指令下发）" % d["name"])

    # M6 定时器在 IF 内
    for m in re.finditer(r"(?is)\bIF\b[^\n]*\bTHEN\b(.*?)\bEND_IF\b", code):
        body = m.group(1)
        for t in re.finditer(r"(?im)^[ \t]*([A-Za-z_]\w*)\s*(?:\(\s*IN\s*:?=|\.IN\s*:=)",
                             body):
            add("MINOR", "R7_TIMER_IN_IF", line_of(code, m.start(1)),
                "%s 在 IF 分支内被调用（TON/R_TRIG 必须无条件每周期刷新）" % t.group(1))

    # M7 CASE 缺 ELSE
    for m in re.finditer(r"(?is)\bCASE\b([^\n]*)\bOF\b(.*?)\bEND_CASE\b", code):
        if not re.search(r"(?im)^[ \t]*ELSE\b", m.group(2)):
            add("MAJOR", "R6_CASE_NO_ELSE", line_of(code, m.start()), "CASE 缺 ELSE 兜底分支")

    # M8 数组下标用实型
    for m in re.finditer(r"\[\s*([a-z_]\w*)\s*\]", code, re.I):
        nm = m.group(1)
        if any(d["name"] == nm and REAL_T.search(d["type"]) for d in ds):
            add("MAJOR", "R17_REAL_INDEX", line_of(code, m.start()), "%s 为实型下标（E059）" % nm)

    # M9 除法无判据（启发式，仅提示）
    divs = list(re.finditer(r"/\s*([A-Za-z_]\w*)", code))
    if divs:
        for m in divs[:6]:
            nm = m.group(1)
            if nm in ("2", "2.0", "100.0", "1000.0", "60.0", "10.0", "6.0"):
                continue
            ln = line_of(code, m.start())
            window = code[max(0, m.start() - 600):m.start()]
            if not re.search(r"(?i)(<>\s*0|>\s*0|EPS|_FLOOR|_MIN|ABS\s*\()", window):
                add("MINOR", "R4_DIV_UNGUARDED", ln, "除以 %s 前 600 字符内未见非零/下限判据" % nm)

    # m1 注释英文（启发式，仅对 VAR_INPUT/OUTPUT）
    lines = src.split("\n")
    for d in ds:
        if d["kind"] not in ("VAR_INPUT", "VAR_OUTPUT"):
            continue
        ln = d["line"] - 1
        seg = lines[ln] if 0 <= ln < len(lines) else ""
        if "(*" not in seg and "//" not in seg:
            add("MINOR", "R5_NO_BILINGUAL", d["line"], "%s 缺中英双语注释" % d["name"])
        else:
            c = seg.split("(*", 1)[-1] if "(*" in seg else seg.split("//", 1)[-1]
            if not re.search(r"[A-Za-z]{3,}", c):
                add("MINOR", "R5_NO_BILINGUAL", d["line"], "%s 注释缺英文（R5）" % d["name"])

    verdict = "BLOCK" if any(i["level"] == "BLOCK" for i in iss) else \
              "MAJOR" if any(i["level"] == "MAJOR" for i in iss) else "PASS"
    return {"file": os.path.basename(path), "path": path, "verdict": verdict,
            "n_block": sum(1 for i in iss if i["level"] == "BLOCK"),
            "n_major": sum(1 for i in iss if i["level"] == "MAJOR"),
            "n_minor": sum(1 for i in iss if i["level"] == "MINOR"),
            "issues": iss}


RULES = """检查项清单（--list-rules）
BLOCK（必须改，否则编译/结构必挂）
  B1 R14_PROPERTY        FB/FC 内 PROPERTY
  B2 R509_DOWNTO         FOR..DOWNTO
  B3 STRUCT_UNCLOSED     VAR/TYPE/FUNCTION/FUNCTION_BLOCK/CASE/IF 缺终结符
  B4 COMMENT_UNBALANCED  注释不配平 / 全角括号误用
  B6 R1_GVL              GVL / VAR_EXTERNAL
  B7 R2_PHYSADDR         %I / %Q / %M
MAJOR（出口闸，R19~R22 —— 历史 100% 缺陷集中区）
  M1 R19_NF_UNGUARDED    实型入参/中间量未做非有限双判
  M2 R19_EXIT_FROZEN     故障分支未改写任何实值出口
  M3 R19_EXIT_MISS       单个实值出口未在故障分支赋值
  M5 R21_NO_SAFE_INIT    保持量无安全侧初值
  M6 R7_TIMER_IN_IF      定时器在 IF 内调用
  M7 R6_CASE_NO_ELSE     CASE 缺 ELSE
  M8 R17_REAL_INDEX      实型作数组下标
MINOR（提示，不阻断）
  B5 R11_NO_SEMI / M4 R20_LATCH_NO_CLEAR / M9 R4_DIV_UNGUARDED / m1 R5_NO_BILINGUAL
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="*")
    ap.add_argument("--batch-dir", default="")
    ap.add_argument("--json", default="")
    ap.add_argument("--list-rules", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args()

    if a.list_rules:
        print(RULES)
        return

    targets = list(a.files)
    if a.batch_dir:
        for f in sorted(os.listdir(a.batch_dir)):
            if f.endswith(".st"):
                targets.append(os.path.join(a.batch_dir, f))
    if not targets:
        print("no files to scan")
        return 2

    res = [check(t) for t in targets if os.path.exists(t)]
    nb = sum(1 for r in res if r["verdict"] == "BLOCK")
    nm = sum(1 for r in res if r["verdict"] == "MAJOR")
    npass = sum(1 for r in res if r["verdict"] == "PASS")
    if not a.quiet:
        print("%-6s %-46s %s" % ("判定", "文件", "BLOCK/MAJOR/MINOR"))
        for r in res:
            if r["verdict"] != "PASS":
                print("%-6s %-46s %d/%d/%d" % (r["verdict"], r["file"][:46],
                                               r["n_block"], r["n_major"], r["n_minor"]))
                for i in r["issues"]:
                    if i["level"] != "MINOR":
                        print("        L%-5d %-22s %s" % (i["line"], i["code"], i["detail"][:100]))
        print("\n合计 %d 件：PASS %d ｜ MAJOR %d ｜ BLOCK %d" % (len(res), npass, nm, nb))
    if a.json:
        io.open(a.json, "w", encoding="utf-8").write(json.dumps(
            {"total": len(res), "pass": npass, "major": nm, "block": nb, "results": res},
            ensure_ascii=False, indent=1))
        print("written", a.json)
    return 1 if (nb or nm) else 0


if __name__ == "__main__":
    sys.exit(main())
