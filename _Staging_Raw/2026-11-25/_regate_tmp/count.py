# -*- coding: utf-8 -*-
import io, os
LIB = r"C:\Library"
files = {
 "FIXED Lyo":  os.path.join(LIB, r"DL_Process\FB_DL_LyoShelfTempRampCtrl.st"),
 "PREFIX Lyo": os.path.join(LIB, r"_Staging_Raw\2026-11-25\_regate_tmp\FB_DL_LyoShelfTempRampCtrl.PREFIX.st"),
 "FIXED Jig":  os.path.join(LIB, r"DL_Process\FB_DL_JiggerBatchRecipeSeq.st"),
 "PREFIX Jig": os.path.join(LIB, r"_Staging_Raw\2026-11-25\_regate_tmp\FB_DL_JiggerBatchRecipeSeq.PREFIX.st"),
}
for k, p in files.items():
    s = io.open(p, encoding="utf-8").read()
    print("%-11s \\n=%d  r91run口径(lines)=%d  CR=%d" % (k, s.count("\n"), s.count("\n") + 1, s.count("\r")))
print()
print("门禁快照(lines 口径): Lyo=259  Jig=403")
