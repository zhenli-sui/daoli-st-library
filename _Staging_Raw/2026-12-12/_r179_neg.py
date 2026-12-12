# -*- coding: utf-8 -*-
"""R179 负向对照：三件已知坏件必须真实出码。"""
import subprocess, re, os

ANSI = re.compile(r"\x1b\[[0-9;]*m")
BASE = r"C:\Library\_Staging_Raw\2026-12-12"
for f in ["E048_undef_call.st", "E006_missing_semicolon.st", "E037_string_to_int.st"]:
    p = os.path.join(BASE, f)
    r = subprocess.run([r"C:\Library\_tools\rusty\plc.exe", "--check",
                        r"C:\Library\_tools\rusty\iec_std_stub.st", p],
                       capture_output=True, text=True, encoding="utf-8", errors="ignore")
    o = ANSI.sub("", (r.stdout or "") + (r.stderr or ""))
    codes = sorted(set(re.findall(r"error\[(E\d+)\]", o)))
    print("%-28s rc=%d codes=%s" % (f, r.returncode, codes))
