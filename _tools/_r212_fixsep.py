# -*- coding: utf-8 -*-
"""规格模块分隔符归正：把条目末尾的  );  改成  ), （避免列表内语法错误）。"""
import io
import re
import sys

for p in sys.argv[1:]:
    t = io.open(p, encoding="utf-8").read()
    t2, n = re.subn(r'"\);\s*\n', '"),\n', t)
    if t2.rstrip().endswith('");'):
        t2 = t2.rstrip()[:-3] + '"),\n'
        n += 1
    io.open(p, "w", encoding="utf-8", newline="\n").write(t2)
    print("fixed %-28s %d" % (p, n))
