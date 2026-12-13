# -*- coding: utf-8 -*-
"""生成池 8：合并池 6/7 中尚未使用的候选（先探名，后写规格）。"""
import glob, io, re, sys
sys.path.insert(0, r"C:\Library\_tools")
import _r213_pool6 as P6
import _r213_pool7 as P7

used = set()
for p in glob.glob(r"C:\Library\_tools\_r213_s*.py"):
    s = io.open(p, encoding="utf-8").read()
    used |= set(re.findall(r'S\(\s*"([A-Za-z0-9_]+)"', s))
    used |= set(re.findall(r'^\s*"([A-Za-z0-9_]+)",\s*PR', s, re.M))

lines = []
seen = set()
n = 0
for mod in (P6, P7):
    for sp in mod.SPECS:
        nm = sp["n"]
        if nm in used or nm in seen:
            continue
        seen.add(nm)
        tg = ", ".join('"%s"' % t for t in sp["tags"])
        lines.append('    ("%s", "%s", [%s]),' % (nm, sp["cat"], tg))
        n += 1

body = "\n".join(lines)
txt = ('# -*- coding: utf-8 -*-\n'
       '"""R213 池 8（池 6/7 未用候选合并，%d 条）。"""\n'
       'PR = "DL_Process"\n\nRAW = [\n%s\n]\n\n'
       'SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]\n'
       'TAGS = {n: t for n, c, t in RAW}\n') % (n, body)
io.open(r"C:\Library\_tools\_r213_pool8.py", "w", encoding="utf-8", newline="\n").write(txt)
print("pool8 written %d" % n)
