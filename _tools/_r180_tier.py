# -*- coding: utf-8 -*-
"""R180 归桶/档位预演：对已写盘清单逐件算 bucket_of / tier，输出分布。

用法: python _r180_tier.py <written.json>
"""
import io
import json
import sys
import collections
import importlib.util

spec = importlib.util.spec_from_file_location("ua", r"C:\Library\_tools\unit_audit.py")
UA = importlib.util.module_from_spec(spec)
try:
    spec.loader.exec_module(UA)
except SystemExit:
    pass


def main():
    d = json.load(io.open(sys.argv[1], encoding="utf-8"))
    tb, bb, low = collections.Counter(), collections.Counter(), []
    for x in d:
        txt = io.open(x["path"], encoding="utf-8", errors="ignore").read()
        q = UA.quality({}, txt)
        t = UA.tier(q)
        b = UA.bucket_of({"name": x["name"], "category": x["cat"], "function_tags": x["tags"]})
        tb[t] += 1
        bb[b] += 1
        if t != "T2":
            low.append((x["name"], t, {k: v for k, v in q.items() if not v}))
    print("件数 %d ｜ 档位 %s" % (len(d), dict(tb)))
    print("桶 %s" % dict(sorted(bb.items())))
    for n, t, miss in low:
        print("  ! %-46s %s 缺 %s" % (n, t, list(miss)))


if __name__ == "__main__":
    main()
