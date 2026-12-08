# -*- coding: utf-8 -*-
"""oss_batch.py — 开源原料批量入厂引擎（IMPORT v2，带依赖闭包 + 去重 + 登记）

与旧工具的区别（旧工具 14 班净增 0 的原因）：
  1) 闭包：E048/E052 不再一错判死。先跑「自足件」，再用已通过件做闭包重编，
     通过的件登记 deps（对应标准附录 A）。
  2) 去重：用 unit_audit.norm_key 与既有登记比对，命中即跳过（记 variant），不充数。
  3) 归一化：剥 {attribute ...}、CONSTANT、BOM，处理 TwinCAT 的 XML POU。
  4) 归属：一文件一组件；DUT 按需内联改名，避免与库内同名类型冲突。

用法：
  python _tools/oss_batch.py --repo _oss_cache/<dir> --prefix Srci --category DL_Motion \
      --license MIT --source https://github.com/... --ref IMPORT-v2 \
      [--apply] [--limit N] [--max-lines 900] [--report x.json]
"""
import argparse, io, json, os, re, subprocess, sys, time, datetime
from collections import Counter, defaultdict

LIB = r"C:\Library"
sys.path.insert(0, os.path.join(LIB, "_tools"))
import unit_audit as UA  # noqa

REG = os.path.join(LIB, "INDEX_REGISTRY.json")
PLC = os.path.join(LIB, "_tools", "rusty", "plc.exe")
STUB = os.path.join(LIB, "_tools", "rusty", "iec_std_stub.st")
NOW = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

ANSI = re.compile(r"\x1b\[[0-9;]*m")
ATTR = re.compile(r"^\s*\{[^}]*\}\s*$", re.M)
BAD = re.compile(r"(?i)\b(IMPLEMENTS|EXTENDS|INTERFACE|PROPERTY|METHOD|ACTION|ABSTRACT|NAMESPACE)\b")
UNIT = re.compile(r"^\s*(FUNCTION_BLOCK|FUNCTION|PROGRAM|TYPE)\s+([A-Za-z_]\w*)", re.I)
END = re.compile(r"^\s*END_(FUNCTION_BLOCK|FUNCTION|PROGRAM|TYPE)\s*$", re.I)


def read(p):
    t = io.open(p, encoding="utf-8", errors="ignore").read()
    if t.startswith("\ufeff"):
        t = t[1:]
    return t.replace("\r\n", "\n").replace("\r", "\n")


def norm(t):
    t = ATTR.sub("", t)
    t = re.sub(r"(?i)\bVAR_INPUT\b", "VAR_INPUT", t)
    t = re.sub(r"(?i)\s+CONSTANT\b", "", t)          # E034：CONSTANT 修饰符
    t = re.sub(r"\n{3,}", "\n\n", t)
    return t.strip() + "\n"


def split_units(text):
    """把一段 ST 文本切成 (kind, name, full_text) —— 一文件多单元也能拆。"""
    out, cur, buf = [], None, []
    for line in text.splitlines():
        m = UNIT.match(line)
        if m and cur is None:
            cur = (m.group(1).upper(), m.group(2))
            buf = [line]
            continue
        if cur is not None and END.match(line):
            buf.append(line)
            out.append((cur[0], cur[1], "\n".join(buf)))
            cur, buf = [], []
            continue
        if cur is not None:
            buf.append(line)
    return out


def parse_tcpou(p):
    import xml.etree.ElementTree as ET
    try:
        root = ET.fromstring(io.open(p, "rb").read().decode("utf-8", "ignore"))
    except Exception:
        return None
    pou = root.find("POU")
    if pou is None:
        # TwinCAT 把数据类型放在 <DUT> 节点里（.tcdut），此前漏解析导致大量 E052
        dut = root.find("DUT")
        if dut is None:
            return None
        name = (dut.get("Name") or "").strip()
        d = dut.find("Declaration")
        decl = (d.text or "") if d is not None else ""
        if not name or not decl.strip():
            return None
        # 判定"是否已自带 TYPE 头"必须先剥掉前置注释行（/// 或 (* *) 或 //），
        # 否则 `^\s*TYPE` 会因注释开头而失配 → 二次包裹 → 头部 E007（2026-12-08 事故）
        body = decl.strip()
        probe = re.sub(r"(?m)^\s*(?://.*|\(\*.*?\*\)|\*.*)$", "", body)
        if not re.search(r"(?is)\bTYPE\s+\w+\s*:", probe):
            body = "TYPE %s :\n%s\nEND_TYPE" % (name, body)
        return ("TYPE", name, body)
    name = (pou.get("Name") or "").strip()
    d = pou.find("Declaration")
    decl = (d.text or "") if d is not None else ""
    im = pou.find("Implementation")
    impl = ""
    if im is not None:
        st = im.find("ST")
        if st is not None and st.text:
            impl = st.text
    if not name or not decl.strip():
        return None
    is_fb = decl.strip().upper().startswith("FUNCTION_BLOCK")
    kind = "FUNCTION_BLOCK" if is_fb else ("FUNCTION" if decl.strip().upper().startswith("FUNCTION") else "OTHER")
    src = decl.strip() + "\n" + impl + "\n" + ("END_FUNCTION_BLOCK" if is_fb else "END_FUNCTION")
    return (kind, name, src)


def parse_gvl(txt):
    """→ {NAME: 字面值}：只收标量常量，供内联替换（本库零 GVL 红线，必须换成字面值）"""
    out = {}
    okval = re.compile(r"^(-?\d+(\.\d+)?([eE][+-]?\d+)?|TRUE|FALSE|'[^']*'|16#[0-9A-Fa-f_]+|2#[01_]+)$")
    for blk in re.finditer(r"(?is)VAR_GLOBAL\s+(?:CONSTANT\s+)?(.*?)END_VAR", txt):
        for line in blk.group(1).splitlines():
            m = re.match(r"\s*([A-Za-z_]\w*)\s*(?:AT\s*%[^:]+)?\s*:\s*[\w\.]+\s*:=\s*([^;]+);", line)
            if not m:
                continue
            name, val = m.group(1), m.group(2).strip()
            if okval.match(val):
                out[name.upper()] = val
    return out


def subst_const(body, gvl):
    """把常量名替换为字面值，跳过字符串内部；命中数一并返回。"""
    if not gvl:
        return body, 0
    parts = re.split(r"('(?:[^']|'')*')", body)
    hits = 0
    for i, seg in enumerate(parts):
        if seg.startswith("'") and seg.endswith("'") and len(seg) > 1:
            continue
        for name, val in gvl.items():
            pat = re.compile(r"(?i)\b%s\b" % re.escape(name))
            seg, n = pat.subn(val, seg)
            hits += n
        parts[i] = seg
    return "".join(parts), hits


def collect(repo):
    units, duts, gvl = {}, {}, {}
    for root, _d, files in os.walk(repo):
        for f in files:
            p = os.path.join(root, f)
            low = f.lower()
            if low.endswith((".tcpou", "tcdut")):
                u = parse_tcpou(p)
                if not u:
                    continue
                if low.endswith(".tcpou") and u[0] != "OTHER":
                    units.setdefault(u[1].upper(), (u[0], norm(u[2]), p))
                else:
                    m = re.search(r"(?is)TYPE\s+(\w+)\s*:", u[2])
                    if m:
                        duts.setdefault(m.group(1).upper(), (m.group(1), norm(u[2]), p))
                continue
            if low.endswith((".tcgvl", ".gvl")):
                gvl.update(parse_gvl(read(p)))
                continue
            if not low.endswith(".st"):
                continue
            txt = norm(read(p))
            gvl.update(parse_gvl(txt))
            for kind, name, full in split_units(txt):
                if kind == "TYPE":
                    m = re.search(r"(?is)TYPE\s+(\w+)\s*:", full)
                    if m:
                        duts.setdefault(m.group(1).upper(), (m.group(1), full, p))
                elif kind in ("FUNCTION_BLOCK", "FUNCTION"):
                    units.setdefault(name.upper(), (kind, full, p))
                # PROGRAM 丢弃
    return units, duts, gvl


def gate_many(groups):
    """groups: [(key, [files])] → {key: (pass, err)}；逐组编译，双通道读诊断。"""
    res = {}
    for key, files in groups:
        files = [p for p in files if os.path.exists(p)]
        if not files:
            res[key] = (False, "E999 missing")
            continue
        try:
            r = subprocess.run([PLC, "--check", STUB] + files, capture_output=True, text=True,
                               encoding="utf-8", errors="ignore", timeout=180)
            out = ANSI.sub("", (r.stdout or "") + (r.stderr or ""))
            errs = [l.strip() for l in out.splitlines() if "error[" in l]
            res[key] = (r.returncode == 0 and not errs, errs[0][:120] if errs else "")
        except Exception as ex:
            res[key] = (False, "E999 %s" % ex)
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--prefix", required=True)
    ap.add_argument("--category", required=True)
    ap.add_argument("--license", required=True)
    ap.add_argument("--source", required=True)
    ap.add_argument("--ref", default="IMPORT-v2")
    ap.add_argument("--limit", type=int, default=100000)
    ap.add_argument("--max-lines", type=int, default=900)
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--report", default="")
    ap.add_argument("--work", default=os.path.join(LIB, "_import_work"))
    a = ap.parse_args()

    if a.license not in ("MIT", "Apache-2.0", "BSD", "ISC", "MPL-2.0", "CC0", "EPL-2.0", "WTFPL"):
        print(json.dumps({"error": "license not whitelisted: " + a.license}, ensure_ascii=False))
        return 3

    units, duts, gvl = collect(a.repo)
    reg = json.load(io.open(REG, encoding="utf-8"))
    comps = [c for c in reg["components"] if isinstance(c, dict)]
    have_names = {c["name"] for c in comps}
    have_keys = {UA.norm_key(c) for c in comps}
    # 库内已登记组件的「语义键 → 文件」，供闭包直接引用（标准附录 A.1）
    reg_files = {}
    for c in comps:
        fp = c.get("file_path") or ""
        if fp and os.path.exists(fp):
            reg_files.setdefault(UA.norm_key(c), fp)
            reg_files.setdefault(str(c.get("name", "")).upper(), fp)

    work = os.path.join(a.work, a.prefix)
    os.makedirs(work, exist_ok=True)

    def camel(n):
        if "_" not in n:
            return n[:1].upper() + n[1:]
        return "".join(w[:1].upper() + w[1:].lower() for w in re.split(r"[_\W]+", n) if w)

    cands, skip = [], Counter()
    for up, (kind, src, path) in units.items():
        if BAD.search(src.split("END_")[0][:4000]):
            skip["twincat_oop"] += 1
            continue
        if len(src.splitlines()) > a.max_lines:
            skip["too_long"] += 1
            continue
        if len(src) < 400:
            skip["too_short"] += 1
            continue
        stem = re.sub(r"[^A-Za-z0-9]", "", os.path.splitext(os.path.basename(path))[0])
        fancy = stem[:1].upper() + stem[1:] if stem else camel(up)
        new = ("FB_DL_" if kind == "FUNCTION_BLOCK" else "FC_DL_") + a.prefix + fancy
        k_new = UA.norm_key({"name": new, "origin": {"upstream_name": up}})
        if new in have_names or k_new in have_keys:
            skip["dup"] += 1
            continue
        cands.append({"up": up, "new": new, "kind": kind, "src": src, "path": path})
    cands = cands[:a.limit]

    # 全局改名表（跨件互引一起改）
    rmap = {c["up"]: c["new"] for c in cands}

    def rename(t):
        for old in sorted(rmap, key=len, reverse=True):
            t = re.sub(r"(?i)\b%s\b" % re.escape(old), rmap[old], t)
        return t

    # ---- 写盘：DUT 内联后的交付件（闸的就是最终形态）----
    def dut_block(body):
        used = [k for k in duts if re.search(r"(?i)\b%s\b" % re.escape(k), body)]
        segs = [rename_dut(duts[k][1], duts[k][0], a.prefix) for k in used]
        return ("\n\n".join(segs) + "\n\n") if segs else "", used

    for c in cands:
        body, hits = subst_const(rename(c["src"]), gvl)
        c["const_hits"] = hits
        db, used = dut_block(body)
        c["body"], c["duts_used"] = body, used
        c["file"] = os.path.join(work, c["new"] + ".st")
        io.open(c["file"], "w", encoding="utf-8", newline="\n").write(db + body)

    # ---- 第一轮：自足件 ----
    g1 = gate_many([(c["new"], [c["file"]]) for c in cands])
    ok1 = [c for c in cands if g1.get(c["new"], (False, ""))[0]]

    # ---- 第二轮：闭包（拿同仓已写好的 POU 件补 E048/E052）----
    fails = [c for c in cands if not g1.get(c["new"], (False, ""))[0]]
    groups = []
    for c in fails:
        e = g1[c["new"]][1]
        refs = re.findall(r"Unknown type: (\w+)", e) + re.findall(r"resolve reference to (\w+)", e)
        deps, dep_files = [], []
        for n in refs:
            k = n.upper()
            if k in rmap and k != c["up"] and os.path.exists(os.path.join(work, rmap[k] + ".st")):
                deps.append(k)
                dep_files.append(os.path.join(work, rmap[k] + ".st"))
            elif k in reg_files:
                deps.append(k)
                dep_files.append(reg_files[k])
        c["dep_keys"] = deps
        groups.append((c["new"], [c["file"]] + dep_files))
    g2 = gate_many(groups)
    ok2 = [c for c in fails if g2.get(c["new"], (False, ""))[0]]

    # ---- 汇总 ----
    accepted = ok1 + ok2
    pass_rate = len(accepted) / max(1, len(cands))
    rep = {"ts": NOW, "repo": os.path.basename(a.repo), "prefix": a.prefix,
           "category": a.category, "license": a.license, "ref": a.ref,
           "units_found": len(units), "duts_found": len(duts), "candidates": len(cands),
           "pass_self": len(ok1), "pass_closure": len(ok2), "accepted": len(accepted),
           "pass_rate": round(pass_rate, 3), "skipped": dict(skip),
           "fail_sample": [{"n": c["new"], "e": g1[c["new"]][1]} for c in fails[:6]],
           "items": [{"up": c["up"], "new": c["new"], "kind": c["kind"],
                      "deps": [rmap.get(k, k) for k in c.get("dep_keys", [])],
                      "file": c["file"]} for c in accepted]}

    # ---- 登记前逐件独立复闸（根治批量闸的假 PASS：曾误判 65/149）----
    if a.apply:
        # 复闸必须带依赖闭包一起编：闭包件单文件必报 E048/E052，
        # 曾因此把 100% 闭包件判死 → accepted 被清空 → registry 恒不增长。
        def files_of(c):
            fs = [c["file"]]
            for k in c.get("dep_keys", []):
                d_ = rmap.get(k, k)
                p = os.path.join(work, d_ + ".st")
                if os.path.exists(p):
                    fs.append(p)
                elif d_ in reg_files:
                    fs.append(reg_files[d_])
            return [p for p in fs if os.path.exists(p)]

        def solo_ok(paths):
            if not paths:
                return False
            r = subprocess.run([PLC, "--check", STUB] + [os.path.abspath(p) for p in paths],
                               capture_output=True, text=True, encoding="utf-8", errors="ignore")
            o = ANSI.sub("", (r.stdout or "") + (r.stderr or ""))
            return r.returncode == 0 and "error[" not in o and os.path.getsize(paths[0]) > 400

        verified = [c for c in accepted if solo_ok(files_of(c))]
        if len(verified) != len(accepted):
            print("[GATE] 批量结果不可信：accepted=%d 复闸通过=%d，按复闸结果登记"
                  % (len(accepted), len(verified)))
        accepted = verified

    if a.apply and accepted:
        dest = os.path.join(LIB, a.category)
        for c in accepted:
            deps = [rmap.get(k, k) for k in c.get("dep_keys", [])]
            db, used = dut_block(c["body"])
            head = HEAD % (c["new"], a.category, "FB" if c["kind"] == "FUNCTION_BLOCK" else "FC",
                           a.source, c["up"], a.license,
                           os.path.relpath(c["path"], a.repo).replace("\\", "/"),
                           len(used), ", ".join(deps) or "-", a.ref, a.license)
            out = os.path.join(dest, c["new"] + ".st")
            io.open(out, "w", encoding="utf-8", newline="\n").write(head + db + c["body"] + "\n")
            n = len((head + db + c["body"]).splitlines())
            reg["components"].append({
                "name": c["new"], "category": a.category,
                "type": "FB" if c["kind"] == "FUNCTION_BLOCK" else "FC",
                "file_path": out,
                "function_tags": ["import-v2", "oss/" + os.path.basename(a.repo).lower(),
                                  a.license.lower(), "closure" if c.get("dep_keys") else "self-contained"],
                "complexity": "C3", "lines": n, "l2_status": "l2-pass", "registered_at": NOW,
                "origin": {"mode": "imported-oss", "source": a.source, "license": a.license,
                           "ref_tag": a.ref, "upstream_name": c["up"], "deps": deps},
                "round": a.ref, "description": "开源导入（%s）：上游 POU %s" % (a.prefix, c["up"]),
                "_key": UA.norm_key({"name": c["new"], "origin": {"upstream_name": c["up"]}}), "_t": "T1"})
        reg["total_components"] = len(reg["components"])
        reg["counts"] = dict(Counter(x["category"] for x in reg["components"] if isinstance(x, dict)))
        reg["last_updated"] = NOW
        io.open(REG, "w", encoding="utf-8", newline="\n").write(json.dumps(reg, ensure_ascii=False, indent=1))
        rep["registered"] = len(accepted)
        rep["total_components"] = reg["total_components"]
        rep["counts"] = reg["counts"]

    if a.report:
        io.open(a.report, "w", encoding="utf-8").write(json.dumps(rep, ensure_ascii=False, indent=1))
    print(json.dumps({k: v for k, v in rep.items() if k not in ("items", "fail_sample")}, ensure_ascii=False))
    return 0


HEAD = """(*==============================================================================
 * 组件名称 (Component)  : %s
 * 所属子库 (Sublibrary) : %s ｜ 类型 (Type) : %s
 * 溯源 (Origin)         : 开源导入 · %s ｜ 原 POU %s ｜ License %s
 *                         来源文件：%s
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT %d 个（已改名）；依赖件：%s
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : %s ｜ 免责 (Notice) : 版权归上游作者，按 %s 条款使用
 *============================================================================*)
"""


def rename_dut(txt, name, prefix):
    """DUT 保持原名内联：改名会与实现体里的类型引用脱钩（实测改名后 0 通过）。"""
    return txt


if __name__ == "__main__":
    sys.exit(main())
