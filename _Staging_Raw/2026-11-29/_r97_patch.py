# -*- coding: utf-8 -*-
"""R97 定点插入器（缺陷 A / 缺陷 B）

纪律：
  - 只在「VAR CONSTANT 块」与「普通 VAR 块」的 END_VAR 之前各插声明行；
  - 不移动、不改写任何已存在的行；不动逻辑、不动注释、不改接口；
  - 只补「使用但未声明」的名字（已声明者不重复插入），幂等；
  - 逆序施加插入点，避免行号漂移。

用法：
    python _r97_patch.py --list <files.txt>            # 只报告将插入什么
    python _r97_patch.py --apply <files.txt>           # 落盘（先写 .bak_r97 备份）
"""
import io, os, re, shutil, sys
import importlib.util

_HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("r97scan", os.path.join(_HERE, "_r97_scan.py"))
SCAN = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(SCAN)

CONST_TEXT = {
    "cNone":   "    cNone : UINT := 0;   // 成因码：无故障 / cause code none",
    "cNonFin": "    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite",
    "cDom":    "    cDom : UINT := 2;   // 成因码：越域 / cause out of domain",
}
BOOL_TEXT = {
    "xFinAll": "    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag",
    "xMidFin": "    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag",
}
ORDER_CONST = ["cNone", "cNonFin", "cDom"]
ORDER_BOOL = ["xFinAll", "xMidFin"]


def plan(path):
    """返回 [(insert_at_line_1based, [text...], block_label)]"""
    r = SCAN.analyze(path)
    if not r["missing"]:
        return [], r
    const_blk = [b for b in r["blocks"] if b["kind"] == "VAR" and b["const"]]
    var_blk = [b for b in r["blocks"] if b["kind"] == "VAR" and not b["const"]]
    miss_c = [n for n in ORDER_CONST if n in r["missing"]]
    miss_b = [n for n in ORDER_BOOL if n in r["missing"]]
    acts = []
    if miss_c:
        if not const_blk:
            raise SystemExit("!! %s 无 VAR CONSTANT 块，需新建块（本脚本不自动建块，须人工）" % r["file"])
        acts.append((const_blk[-1]["endvar"], [CONST_TEXT[n] for n in miss_c], "VAR CONSTANT"))
    if miss_b:
        if not var_blk:
            raise SystemExit("!! %s 无普通 VAR 块，需新建块（本脚本不自动建块，须人工）" % r["file"])
        acts.append((var_blk[-1]["endvar"], [BOOL_TEXT[n] for n in miss_b], "VAR"))
    return acts, r


def main():
    args = sys.argv[1:]
    apply_it = "--apply" in args
    args = [a for a in args if not a.startswith("--")]
    files = [l.strip() for l in io.open(args[0], encoding="utf-8") if l.strip()]

    nA = nB = fA = fB = 0
    for f in files:
        acts, r = plan(f)
        if not acts:
            print("  SKIP  %-42s 无需插入" % r["file"])
            continue
        # newline="" 关闭通用换行翻译：原文件为 CRLF，读入的每行尾保留 \r，
        # 原样 join 回去可保证**未插入的每一行字节级不变**（否则整文件行尾被改成 LF）。
        raw = io.open(f, encoding="utf-8", newline="").read()
        nl = "\r\n" if "\r\n" in raw else "\n"
        lines = raw.split(nl)
        for at, texts, label in sorted(acts, key=lambda x: -x[0]):     # 逆序施加
            idx = at - 1                                                # 0-based END_VAR 下标
            assert lines[idx].strip().upper() == "END_VAR", (f, at, lines[idx])
            lines[idx:idx] = texts
            if label == "VAR CONSTANT":
                nA += len(texts); fA += 1
            else:
                nB += len(texts); fB += 1
        if apply_it:
            if not os.path.exists(f + ".bak_r97"):
                shutil.copyfile(f, f + ".bak_r97")
            io.open(f, "w", encoding="utf-8", newline="").write(nl.join(lines))
        print("  %s %-42s +%s" % ("PATCH" if apply_it else "DRY  ", r["file"],
              " ".join("%s:%d" % (l, len(t)) for _, t, l in sorted(acts, key=lambda x: -x[0]))))
    print("\n%s A: %d 件 / %d 行 ｜ B: %d 件 / %d 行" %
          ("APPLIED" if apply_it else "DRY-RUN", fA, nA, fB, nB))


if __name__ == "__main__":
    main()
