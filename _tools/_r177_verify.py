# -*- coding: utf-8 -*-
"""R177 核验：换序复测 + 负向对照 + 体积/注释检查"""
import os, re, subprocess, io

PLC = r"C:\Library\_tools\rusty\plc.exe"
STUB = r"C:\Library\_tools\rusty\iec_std_stub.st"
ANSI = re.compile(r"\x1b\[[0-9;]*m")
ERR = re.compile(r"error\[(E\d+)\]")


def run(args, timeout=240):
    r = subprocess.run(args, capture_output=True, text=True, encoding="utf-8",
                       errors="ignore", timeout=timeout)
    o = ANSI.sub("", (r.stdout or "") + "\n" + (r.stderr or ""))
    return r.returncode, o, sorted(set(ERR.findall(o)))


def check(path, swap=False):
    if swap:
        args = [PLC, "--check", os.path.abspath(path), STUB]
    else:
        args = [PLC, "--check", STUB, os.path.abspath(path)]
    rc, o, codes = run(args)
    return rc, codes


FILES = [
    r"C:\Library\DL_Process\FC_DL_LimeKilnCalcinationZoneCalc.st",
    r"C:\Library\DL_Process\FC_DL_CementKnBaghousePulseChk.st".replace("CementKn", "CementKiln"),
    r"C:\Library\DL_Process\FC_DL_FloatGlassTinBathGasRatioCalc.st",
    r"C:\Library\DL_Process\FC_DL_VanadiumFlowBatterySocEst.st",
    r"C:\Library\DL_Process\FC_DL_CablePartialDischargeSevCalc.st",
    r"C:\Library\DL_Comm\FC_DL_LonWorksFrameChecksumCalc.st",
    r"C:\Library\DL_Comm\FC_DL_ARINC1553CommandFrameChk.st",
    r"C:\Library\DL_Diag\FC_DL_DiagWienerProcessRulCalc.st",
]

print("=== 换序复测（源文件在前、stub 在后）===")
bad = 0
for p in FILES:
    rc, codes = check(p, swap=True)
    ok = (rc == 0 and not codes)
    print("  %-46s rc=%d %s %s" % (os.path.basename(p), rc, codes, "OK" if ok else "MISMATCH"))
    if not ok:
        bad += 1
print("换序一致 %d/%d" % (len(FILES) - bad, len(FILES)))

NEG = {
    "E048_undef_call.st": """FUNCTION NEG_UNDEF : BOOL
VAR_INPUT
    bA : BOOL; // 输入 / input
END_VAR
NEG_UNDEF := bA AND FC_NOT_EXIST_XYZ(TRUE); // 调用未定义函数 / undefined call
END_FUNCTION
""",
    "E006_missing_semicolon.st": """FUNCTION NEG_SEMI : BOOL
VAR_INPUT
    bA : BOOL; // 输入 / input
END_VAR
NEG_SEMI := bA AND TRUE // 缺分号 / missing semicolon
END_FUNCTION
""",
    "E037_string_to_int.st": """FUNCTION NEG_TYPE : INT
VAR_INPUT
    iV : INT; // 输入 / input
END_VAR
NEG_TYPE := 'abc'; // STRING 赋 INT / string to int
END_FUNCTION
""",
}

print("\n=== 负向对照 ===")
tmpdir = r"C:\Library\_Staging_Raw\2026-12-12"
os.makedirs(tmpdir, exist_ok=True)
rec = {}
for name, txt in NEG.items():
    p = os.path.join(tmpdir, name)
    io.open(p, "w", encoding="utf-8", newline="\r\n").write(txt)
    rc, o, codes = run([PLC, "--check", STUB, os.path.abspath(p)])
    rec[name] = {"rc": rc, "codes": codes}
    print("  %-28s rc=%d codes=%s" % (name, rc, codes))
print("负向真实出码 %d/%d" % (sum(1 for v in rec.values() if v["codes"]), len(rec)))

print("\n=== 体积与注释检查（40 件）===")
ALL = [f for f in os.listdir(r"C:\Library\DL_Process") if os.path.getmtime(os.path.join(r"C:\Library\DL_Process", f)) > 0]
import json
names = io.open(r"C:\Library\_Staging_Raw\_r177_names.txt", encoding="utf-8").read().split() if os.path.exists(r"C:\Library\_Staging_Raw\_r177_names.txt") else []
