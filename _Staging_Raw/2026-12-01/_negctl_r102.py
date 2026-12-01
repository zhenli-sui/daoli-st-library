# -*- coding: utf-8 -*-
"""R102 复裁负向对照：构造 6 个投毒/回归样本 + 1 个「闸序回退」样本。
只写 _Staging_Raw 下的副本，绝不改动 C:\\Library\\DL_* 源文件。
"""
import io, os, re

LIB = r"C:\Library"
OUT = os.path.join(LIB, "_Staging_Raw", "2026-12-01", "_negctl_R102")
os.makedirs(OUT, exist_ok=True)

A = os.path.join(LIB, "DL_Motion", "FB_DL_BofLadleTiltAxisLimit.st")
B = os.path.join(LIB, "DL_Algo", "FB_DL_GalvZincPotTempCtrl.st")

a = io.open(A, encoding="utf-8").read()
b = io.open(B, encoding="utf-8").read()
la, lb = a.split("\n"), b.split("\n")


def wr(name, text):
    p = os.path.join(OUT, name)
    io.open(p, "w", encoding="utf-8").write(text)
    print("WROTE", p)
    return p


# m1 缺 END_IF（件1 L101 的 END_IF）
m1 = [x for i, x in enumerate(la, 1) if i != 101]
wr("N1_missing_END_IF.st", "\n".join(m1))

# m2 缺 END_VAR（件2 L72 第二个 VAR 段的 END_VAR）
m2 = [x for i, x in enumerate(lb, 1) if i != 72]
wr("N2_missing_END_VAR.st", "\n".join(m2))

# m3 未声明符号（件1 L119 写点改名）
m3 = list(la); assert "_eCauseLatch := _eCause;" in m3[118]
m3[118] = m3[118].replace("_eCauseLatch", "_eCauseLatchGhost")
wr("N3_undeclared_sym.st", "\n".join(m3))

# m4 回归：把 E048 缺陷原样注回（L231 去下划线）→ 检验闸对「本修复」的拦截力
m4 = list(la); assert "(_eCauseLatch = " in m4[230]
m4[230] = m4[230].replace("_eCauseLatch", "eCauseLatch")
wr("N4_e048_relapse.st", "\n".join(m4))

# m5 单 token 污染（件2 L188 求和表达式悬空 +）
m5 = list(lb); assert m5[187].strip().startswith("_fSumU :=")
m5[187] = "_fSumU := _afU[1] + _afU[2] + ;"
wr("N5_token_poison.st", "\n".join(m5))

# m6 缺 END_METHOD（合成件：METHOD 块直落 END_FUNCTION_BLOCK）
m6 = """FUNCTION_BLOCK FB_DL_TestMethod
VAR_INPUT
    fIn : LREAL;    // 输入 / input
END_VAR
METHOD PRIVATE mFoo : LREAL
VAR_INPUT
    fA : LREAL;     // 甲 / a
END_VAR
mFoo := fA;         // 直通 / passthrough
END_FUNCTION_BLOCK
"""
wr("N6_missing_END_METHOD.st", m6)

# m7 闸序回退：把 _fSumU 求和移回出口闸之后（复现首裁 MINOR：闸读上拍值）
# 语义缺陷，检验 L1/L2 是否能发现（预期：都不能 → 只能靠 S4 人工判序）
m7 = [x for i, x in enumerate(lb, 1) if i != 188]
# 插入点：段 9 之前（原 L200 注释行前）
idx = next(i for i, x in enumerate(m7) if "唯一最终出口段" in x) - 1
m7.insert(idx, "_fSumU := _afU[1] + _afU[2] + _afU[3];")
wr("N7_sum_after_gate.st", "\n".join(m7))
