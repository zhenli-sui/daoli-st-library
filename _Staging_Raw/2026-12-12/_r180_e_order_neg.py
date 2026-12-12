# -*- coding: utf-8 -*-
"""班3 抽检换序复测 8 件 + 负向对照 5 件。"""
import io
import os
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_gate as GT

lst = [l.strip() for l in io.open(r"C:\Library\_Staging_Raw\2026-12-12\_e_all.txt",
                                 encoding="utf-8") if l.strip()]
pick = [lst[0], lst[11], lst[26], lst[38], lst[52], lst[66], lst[79], lst[93]]
print("== 换序复测（--order：文件在前、stub 在后）")
ok = 0
for p in pick:
    r = GT.check(p, stub_first=False)
    print("  %s %s" % ("PASS" if r["ok"] else "FAIL", os.path.basename(p)), r["why"])
    ok += 1 if r["ok"] else 0
print("== --order: %d/%d PASS" % (ok, len(pick)))

print("== 负向对照")
neg = [
    (r"C:\Library\_Staging_Raw\_r180_neg\neg_e048.st", "E048 未声明标识符"),
    (r"C:\Library\_Staging_Raw\_r180_neg\neg_e006e007.st", "E006/E007 语法错"),
    (r"C:\Library\_Staging_Raw\_r180_neg\neg_e037.st", "E037 类型不匹配"),
]
miss = 0
for p, tag in neg:
    if not os.path.exists(p):
        print("  MISS %s" % p)
        miss += 1
        continue
    r = GT.check(p)
    print("  %s %s → %s" % ("REJECTED(正确)" if not r["ok"] else "!! 误判通过", tag, r["why"][:90]))
print("== 负向缺失 %d 件" % miss)
