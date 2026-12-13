# -*- coding: utf-8 -*-
"""R194 负向对照：构造已知错误件，只认编译器真实出码（不带体积条件）。"""
import io
import os
import re
import subprocess
import sys

LIB = r"C:\Library"
PLC = r"C:\Library\_tools\rusty\plc.exe"
STUB = r"C:\Library\_tools\rusty\iec_std_stub.st"
ANSI = re.compile(r"\x1b\[[0-9;]*m")
OUT = r"C:\Library\_Staging_Raw\2026-12-13\_neg194"
os.makedirs(OUT, exist_ok=True)

HDR = "FUNCTION {n} : REAL\nVAR_INPUT\n    a : REAL;\nEND_VAR\nVAR_OUTPUT\n    bOk : BOOL;\nEND_VAR\n"

CASES = {
    # E048 调用未定义函数
    "E048": HDR.format(n="NEG_Bad_UndefinedCall") + "    bOk := FALSE;\n    " +
            "NEG_Bad_UndefinedCall := NoSuchFunctionAtAll(a);\n    bOk := TRUE;\nEND_FUNCTION\n",
    # E006+E007 缺分号 + 块不闭合
    "E006": HDR.format(n="NEG_Bad_MissingSemi") + "    bOk := FALSE\n    " +
            "NEG_Bad_MissingSemi := a;\nEND_FUNCTION\n",
    # E037 STRING 赋给 REAL
    "E037": HDR.format(n="NEG_Bad_StringToReal") + "    bOk := FALSE;\n    " +
            "NEG_Bad_StringToReal := 'abc';\n    bOk := TRUE;\nEND_FUNCTION\n",
}

res = {}
for tag, src in CASES.items():
    p = os.path.join(OUT, "neg_%s.st" % tag)
    io.open(p, "w", encoding="utf-8").write(src)
    r = subprocess.run([PLC, "--check", STUB, p], capture_output=True, text=True,
                       encoding="utf-8", errors="replace", cwd=LIB)
    blob = ANSI.sub("", (r.stdout or "") + "\n" + (r.stderr or ""))
    codes = sorted(set(re.findall(r"error\[(E\d+)\]", blob)))
    res[tag] = dict(rc=r.returncode, codes=codes)
    print("负向 %-5s rc=%d 实际出码 %s" % (tag, r.returncode, ",".join(codes) or "无"))

bad = [k for k, v in res.items() if not v["codes"]]
print("负向有效 %d/%d" % (len(res) - len(bad), len(res)), "｜无效:", bad or "无")
sys.exit(0 if not bad else 1)
