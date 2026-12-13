# -*- coding: utf-8 -*-
"""R195 负向对照：构造 4 类必错件，只认编译器真实 error 码（不带体积条件）。"""
import os
import re
import subprocess
import sys
import tempfile

LIB = r"C:\Library"
PLC = r"C:\Library\_tools\rusty\plc.exe"
STUB = r"C:\Library\_tools\rusty\iec_std_stub.st"
ANSI = re.compile(r"\x1b\[[0-9;]*m")

CASES = {
    "E048_undef_call": """FUNCTION FC_DL_NegUndef : REAL
VAR_INPUT
    rA : REAL;                       // 入参
END_VAR
VAR_OUTPUT
    bOk : BOOL;                      // 有效标志
END_VAR
    FC_DL_NotExistAnywhere(rA);      // 调用未定义函数
    bOk := TRUE;                     // 置位
    FC_DL_NegUndef := rA;            // 返回
END_FUNCTION
""",
    "E006_missing_semicolon": """FUNCTION FC_DL_NegSemi : REAL
VAR_INPUT
    rA : REAL;                       // 入参
END_VAR
VAR_OUTPUT
    bOk : BOOL;                      // 有效标志
END_VAR
    bOk := TRUE                      // 缺分号
    FC_DL_NegSemi := rA;             // 返回
END_FUNCTION
""",
    "E037_string_to_real": """FUNCTION FC_DL_NegStr : REAL
VAR_INPUT
    rA : REAL;                       // 入参
END_VAR
VAR_OUTPUT
    bOk : BOOL;                      // 有效标志
END_VAR
    rA := SQRT('abc');               // STRING 参与数值运算
    bOk := TRUE;                     // 置位
    FC_DL_NegStr := rA;              // 返回
END_FUNCTION
""",
    "E032_arg_count": """FUNCTION FC_DL_NegArg : REAL
VAR_INPUT
    rA : REAL;                       // 入参
END_VAR
VAR_OUTPUT
    bOk : BOOL;                      // 有效标志
END_VAR
    rA := LIMIT(0.0, rA);            // 参数个数不足
    bOk := TRUE;                     // 置位
    FC_DL_NegArg := rA;              // 返回
END_FUNCTION
""",
}


def run(path):
    p = subprocess.run([PLC, "--check", STUB, path], capture_output=True, text=True,
                       encoding="utf-8", errors="replace", cwd=LIB)
    blob = ANSI.sub("", (p.stdout or "") + "\n" + (p.stderr or ""))
    codes = sorted(set(re.findall(r"error\[(E\d+)\]", blob)))
    return p.returncode, codes, blob


def main():
    d = os.path.join(LIB, "_Staging_Raw", "2026-12-13", "_neg195")
    os.makedirs(d, exist_ok=True)
    bad = 0
    for nm, src in CASES.items():
        p = os.path.join(d, nm + ".st")
        open(p, "w", encoding="utf-8", newline="\n").write(src)
        rc, codes, blob = run(p)
        ok = (rc != 0 or bool(codes))
        print("%-24s rc=%d  codes=%s  %s" % (nm, rc, ",".join(codes) or "-",
                                             "OK(出码)" if ok else "!! 未出码 rc=0"))
        if not ok:
            bad += 1
            print(blob[:400])
    print("负向 %d/%d 出码" % (len(CASES) - bad, len(CASES)))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
