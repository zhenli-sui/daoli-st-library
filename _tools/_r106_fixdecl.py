# -*- coding: utf-8 -*-
"""R106 WS-06 机械补声明（最小干预）：为 R105 孤儿在制件补齐遗漏的实例/暂存声明。
只增声明，不改任何可执行语句、不改逻辑。用法：python _r106_fixdecl.py <file...> [--apply]
"""
import re, io, sys, os

STD = set("""abs sqrt min max limit sel mux expt ln log exp trunc shl shr rol ror move
time_to_lreal lreal_to_time int_to_real real_to_int real_to_lreal lreal_to_real
bool_to_int int_to_bool real_to_bool time_to_dint dint_to_time
sin cos tan asin acos atan add sub mul div mod expt
""".split())
KW = set("""if then else elsif end_if for to by do end_for while end_while repeat until end_repeat
case of end_case return exit function function_block program var var_input var_output
var_in_out var_temp var_global end_var type end_type struct end_struct array of
and or xor not mod true false""".split())


def decls_of(src):
    d = set()
    for m in re.finditer(r"^\s*([A-Za-z_]\w*)\s*:\s*(?!=\s*)[A-Za-z_]", src, re.M):
        d.add(m.group(1).lower())
    # 多变量同声明行: a, b, c : TYPE
    for m in re.finditer(r"^\s*((?:[A-Za-z_]\w*\s*,\s*)+[A-Za-z_]\w*)\s*:\s*(?!=\s*)[A-Za-z_]", src, re.M):
        for n in m.group(1).split(","):
            d.add(n.strip().lower())
    return d


def used_of(src):
    body = re.sub(r"\(\*.*?\*\)", " ", src, flags=re.S)
    body = re.sub(r"//.*", " ", body)
    u = {}
    for m in re.finditer(r"\b([A-Za-z_]\w*)\s*\(", body):
        u.setdefault(m.group(1), []).append("call")
    for m in re.finditer(r"\b([A-Za-z_]\w*)\s*\.\s*[A-Za-z]", body):
        u.setdefault(m.group(1), []).append("dot")
    for m in re.finditer(r"^\s*([A-Za-z_]\w*)\s*:=", body, re.M):
        u.setdefault(m.group(1), []).append("assign")
    return u


def infer(name, src, kinds, tmap=None):
    low = name.lower()
    if low.startswith("rt"):
        return "R_TRIG"
    if low.startswith("ft") and not low.startswith("ftemp"):
        return "F_TRIG"
    if low.startswith("ton"):
        return "TON"
    if low.startswith("tof"):
        return "TOF"
    if low.startswith("tp") and len(name) > 2:
        return "TP"
    lines = [l for l in src.splitlines() if re.search(r"\b%s\b" % re.escape(name), l)]
    blob = "\n".join(lines)
    # 右值若为已声明变量，继承其类型
    if tmap:
        for m in re.finditer(r"\b%s\s*:=\s*([A-Za-z_]\w*)\s*;" % re.escape(name), blob):
            if m.group(1).lower() in tmap:
                return tmap[m.group(1).lower()]
    if re.search(r"\b%s\s*:=\s*(TRUE|FALSE)\b" % re.escape(name), blob, re.I):
        return "BOOL"
    if re.search(r"\b(TRUE|FALSE)\s*(=|<>)\s*%s\b" % re.escape(name), blob, re.I):
        return "BOOL"
    if re.search(r"%s\s*:=\s*\w+\.Q\b" % re.escape(name), blob):
        return "BOOL"
    if re.search(r"TIME_TO_\w+\s*\(\s*%s\b" % re.escape(name), blob, re.I):
        return "TIME"
    if re.search(r"%s\s*:=\s*[\w.]*\.ET\b" % re.escape(name), blob):
        return "TIME"
    if re.search(r"%s\s*:=\s*T#" % re.escape(name), blob):
        return "TIME"
    if re.search(r"INT_TO_\w+\s*\(\s*%s\b" % re.escape(name), blob, re.I):
        return "INT"
    if re.search(r"%s\s*:=\s*[^;]*\bINT\b" % re.escape(name), blob):
        return "INT"
    tail = low.rstrip("0123456789")
    if tail.endswith(("code", "cnt", "count", "step", "idx", "len", "no", "id", "src", "seq", "num")):
        return "INT"
    if tail.endswith(("on", "ok", "done", "req", "valid", "blocked", "en", "fin", "flag", "latch", "start", "run", "alarm", "fault", "open", "close")):
        return "BOOL"
    if re.search(r"\b%s\s*:\s*INT\b" % re.escape(name), src):
        return "INT"
    return "REAL"


def init_for(t):
    if t in ("R_TRIG", "F_TRIG", "TON", "TOF", "TP"):
        return ""
    return {"BOOL": " := FALSE", "INT": " := 0", "TIME": " := T#0S"}.get(t, " := 0.0")


def patch(path, apply=False):
    src = io.open(path, encoding="utf-8", errors="ignore").read()
    d = decls_of(src)
    tmap = {}
    for m in re.finditer(r"^\s*([A-Za-z_]\w*)\s*:\s*(BOOL|INT|DINT|REAL|LREAL|TIME|STRING)\b", src, re.M):
        tmap[m.group(1).lower()] = m.group(2)
    u = used_of(src)
    # 枚举成员 / 类型成员（出现在点号右侧）视为已声明
    members = set(m.group(1).lower() for m in re.finditer(r"\.\s*([A-Za-z_]\w*)", src))
    selfname = os.path.splitext(os.path.basename(path))[0].lower()
    missing = []
    for n, ks in u.items():
        low = n.lower()
        if low in d or low in KW or low in STD or low in members or low == selfname:
            continue
        if n.isupper():          # 类型名/关键字大写
            continue
        if re.match(r"^(FC|FB|E|T|ST|I)_DL_", n):
            continue
        if "." in n:
            continue
        missing.append(n)
    missing = sorted(set(missing))
    if not missing:
        return path, []
    lines = ["    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)"]
    for n in missing:
        t = infer(n, src, u.get(n, []), tmap)
        lines.append("    %-24s : %s%s;" % (n, t, init_for(t)))
    # 插入到最后一个裸 VAR 块的 END_VAR 之前
    idx = None
    for m in re.finditer(r"^VAR\s*$", src, re.M):
        seg = src[m.end():]
        e = re.search(r"^END_VAR\s*$", seg, re.M)
        if e:
            idx = m.end() + e.start()
    if idx is None:
        return path, []
    out = src[:idx] + "\n".join(lines) + "\n" + src[idx:]
    if apply:
        io.open(path, "w", encoding="utf-8", newline="\n").write(out)
    return path, missing


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    apply = "--apply" in sys.argv
    for p in args:
        p, miss = patch(p, apply)
        print("%-58s +%d  %s" % (os.path.basename(p), len(miss), ",".join(miss[:8]) + ("..." if len(miss) > 8 else "")))
