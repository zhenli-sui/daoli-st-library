# -*- coding: utf-8 -*-
"""R91 负向对照：自造故障副本 → 跑 l2_check，逐组报命中错误码。"""
import json, os, re, shutil, sys

sys.path.insert(0, r"C:\Library\_tools")
import l2_check as L

BASE = r"C:\Library\DL_Algo\FB_DL_RampSoakProfile.st"
FCB = r"C:\Library\DL_Process\FC_DL_DyeShadeDeltaCalc.st"
D = r"C:\Library\_Staging_Raw\2026-11-25\_negctl"
shutil.rmtree(D, ignore_errors=True)
os.makedirs(D, exist_ok=True)

reg = L.load_registry()
ifaces, _ = L.all_interfaces(use_cache=True)


def mk(name, base, fn):
    src = open(base, encoding="utf-8", errors="ignore").read()
    s2, desc = fn(src)
    assert s2 != src, name + " 未发生变异"
    p = os.path.join(D, name)
    open(p, "w", encoding="utf-8", newline="\n").write(s2)
    return p, desc


def c1(s):
    i = s.index("END_METHOD")
    return s[:i] + s[i + len("END_METHOD"):], "删除 END_METHOD（第1处）"


def c2(s):
    a = s.index("METHOD NextSegOrDone")
    b = s.index("END_METHOD", a) + len("END_METHOD")
    blk = s[a:b]
    rest = s[:a] + s[b:]
    e = rest.rindex("END_FUNCTION_BLOCK")
    return rest[:e] + blk + "\n" + rest[e:], "METHOD 块搬到 END_FUNCTION_BLOCK 之后"


def c3(s):
    m = re.search(r"^(\s*)([A-Za-z_]\w*)(\s*):(\s*)REAL(?![\w])[^;\n]*;", s, re.M)
    return (s[:m.start()] + m.group(1) + m.group(2) + " : FOO_BAR_T;" + s[m.end():],
            "整条 REAL 声明替换为未知类型 FOO_BAR_T")


def c4(s):
    e = s.rindex("END_FUNCTION_BLOCK")
    return s[:e] + "    _zzNotDeclared := 1.0;\n" + s[e:], "插入未声明标识符 _zzNotDeclared"


def c5(s):
    m = re.search(r"^(\s*)([A-Za-z_]\w*)\s*:\s*REAL(?![\w])", s, re.M)
    v = m.group(2)
    e = s.rindex("END_FUNCTION_BLOCK")
    return s[:e] + "    %s := TRUE;\n" % v + s[e:], "REAL 变量 %s 赋 BOOL 字面 TRUE" % v


def c6(s):
    m = re.search(r"^(?![ \t]*(?:FUNCTION_BLOCK|METHOD|VAR|END_VAR|END_METHOD|END_FUNCTION_BLOCK))"
                  r"(\s+[^\n;]+);[ \t]*(?://[^\n]*)?$", s, re.M)
    i = m.end(1)
    return s[:i] + s[i + 1:], "删除语句末尾分号（原 L%d）" % (s.count("\n", 0, m.start()) + 1)


def c7b(s):
    a = s.index("METHOD NextSegOrDone")
    b = s.index("END_METHOD", a)
    return s[:b] + "    METHOD InnerDummy\n    END_METHOD\n" + s[b:], "METHOD 内嵌套 METHOD"


def c8(s):
    e = s.rindex("END_FUNCTION_BLOCK")
    return s[:e] + "    _zzFoo := ZZ_NO_SUCH_FUNC(1.0);\n" + s[e:], "调用未知函数 ZZ_NO_SUCH_FUNC"


def c9(s):
    i = s.rindex("END_FUNCTION")
    return s[:i] + s[i + len("END_FUNCTION"):], "FC 删除 END_FUNCTION"


CASES = [
    ("c1_no_end_method.st", BASE, c1, "缺 END_METHOD"),
    ("c2_method_after_body.st", BASE, c2, "METHOD 置于代码体后"),
    ("c3_unknown_type.st", BASE, c3, "未知类型"),
    ("c4_undeclared_var.st", BASE, c4, "未声明变量"),
    ("c5_type_mismatch.st", BASE, c5, "类型不匹配赋值"),
    ("c6_missing_semicolon.st", BASE, c6, "缺分号"),
    ("c7_nested_method.st", BASE, c7b, "METHOD 内嵌套 METHOD"),
    ("c8_unknown_call.st", BASE, c8, "未知函数调用"),
    ("c9_fc_no_end_function.st", FCB, c9, "FC 缺 END_FUNCTION"),
]

b1 = L.check_one(BASE, reg, ifaces)
b2 = L.check_one(FCB, reg, ifaces)
print("BASELINE %s rc=%s | %s rc=%s" % (os.path.basename(BASE), b1["rc"],
                                        os.path.basename(FCB), b2["rc"]))

out = {"baseline": {"file": os.path.basename(BASE), "rc": b1["rc"],
                    "fc_file": os.path.basename(FCB), "fc_rc": b2["rc"]},
       "total": len(CASES), "hit": 0, "cases": []}
for fn, base, mut, desc in CASES:
    p, d2 = mk(fn, base, mut)
    rc, raw = L.run_check(p, [f for f in ifaces if os.path.abspath(f) != os.path.abspath(p)])
    codes = sorted(set(re.findall(r"error\[(E\d+)\]", raw)))
    m = re.search(r"error\[(E\d+)\]:\s*([^\n]*)", raw)
    first = ("%s %s" % (m.group(1), m.group(2).strip()[:80])) if m else ("rc=%d 无E码" % rc)
    hit = (rc != 0)
    out["hit"] += 1 if hit else 0
    out["cases"].append({"file": fn, "desc": desc, "rc": rc, "codes": codes,
                         "hit": hit, "first": first})
    print("%-26s rc=%s hit=%s codes=%s | %s | %s" % (fn, rc, hit, codes, desc, first))

json.dump(out, open(r"C:\Library\_Staging_Raw\2026-11-25\_negctl_r91.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("NEGCTL hit=%d/%d" % (out["hit"], out["total"]))
