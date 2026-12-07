# -*- coding: utf-8 -*-
"""向 GATE_R91.json 追加 regate 键（文本插入，保持既有 40 行裁决逐字节不变）。"""
import io, json, hashlib

P = r"C:\Library\_Staging_Raw\2026-11-25\GATE_R91.json"
s = io.open(P, encoding="utf-8", newline="").read()
old_rows = json.loads(s)["rows"]
old_rows_hash = hashlib.sha256(json.dumps(old_rows, ensure_ascii=False, sort_keys=True).encode()).hexdigest()

REGATE = """ "regate": {
  "call": 2,
  "mode": "re-adjudication",
  "files": [
   {"file": "FB_DL_LyoShelfTempRampCtrl.st", "verdict": "PASS", "rc": 0, "defect_confirmed": true, "fix_ok": true, "evidence": "PREFIX 副本 L2 rc=0（L2 盲视）；NaN/+Inf/1e30 → 修复前 NaN/+Inf/1e+30，修复后 30.0/30.0/30.0/0.0"},
   {"file": "FB_DL_JiggerBatchRecipeSeq.st", "verdict": "PASS", "rc": 0, "defect_confirmed": true, "fix_ok": true, "evidence": "PREFIX 副本 L2 rc=0（L2 盲视）；NaN/+Inf/1e30 → 修复前 NaN/+Inf/1e+30，修复后 0.0/0.0/0.0"}
  ],
  "root_cause_review": "主因成立：故障侧出口直接引用原始实测入参（与 LIMIT 实现无关，两种口径下出口均为 NaN）。审校席所称 ABS(NaN)>限值 恒假 绕过钳制 属潜在形态而非本缺陷实际成因（修复前 Lyo 段8 后无 ABS 钳制，Jig 仅有 LIMIT），表述过强，已修正",
  "minor": [
   "M1 边界塌陷（双件）：NOT (x > -300 AND x < 300) 对恰 ±300.0 亦返回 TRUE，而配置域闸为闭区间 ABS(x) <= 300，故 fTargetC/fTempC = 300.0 合法放行时出口由 300 塌为 0.0；建议改 NOT (x >= -300 AND x <= 300)（NaN 仍全假 → 仍 TRUE，NaN-safe），下轮编码席执行",
   "M2 文档漂移（Jig:39-40）：头部仍写 故障侧 fTempSpC := fTempC，与代码 := _fSpC 不符，须同步注释",
   "M3 语义重定义（Lyo，需主控确认）：故障相 _fSpC 不随实测更新，故有限值故障场景出口由 实测温度 变为 最后内部设定值（模型 实测25/SP30：前 25 → 后 30）；方向位已清零、值域受限，属可辩护的保持最后良好设定值，但为超出缺陷本身的非零行为变更且头部未声明；:21 段号口径（段7 vs 段9）为既存不准，可一并更正"
  ],
  "scope": {
   "declared_changes": 2,
   "line_accounting": {"FB_DL_LyoShelfTempRampCtrl.st": {"gate_lines": 259, "now_lines": 266, "delta": 7, "new_segment_lines": 11, "unaccounted": -4},
                       "FB_DL_JiggerBatchRecipeSeq.st": {"gate_lines": 403, "now_lines": 409, "delta": 6, "new_segment_lines": 7, "unaccounted": -1}},
   "finding": "行数收支不平（净 -4 / -1）：结构计数（CASE 1/1、IF 18/18 与 22/22）与接口零改动表明无结构性增删，最可能为注释重排，但无法仅凭行数证明；要求主控披露或提供门禁时 sha256 基线。不改判 PASS"
  },
  "tool_issue": "dl_gate.py:284 declared 集未纳入 TYPE...END_TYPE 与 FUNCTION_BLOCK 名，local_pat(:285) 又匹配 E_/FB_ 前缀 → --strict-decl 下两件各 2 条 F_DECL_MAYBE 误报；默认口径 PASS / BLOCK 0；真编译器 L2 rc=0 已证声明完整。挂 _tools 维护账",
  "vector_gap": "本 2 件仍无 _TESTS/<Name>.json；NaN / ±300 / Inf 结论来自语义模型（_regate_tmp/regate_model.py），不能替代 IEC 运行期向量，入库前须补",
  "note": "原缺陷成立且可达（修复前副本 L2 亦 PASS → 属能编译的运行期缺陷，只有静态推理+向量能拦）；修复方向正确有效，Jig 在 fTempC 有限时行为与改前完全等价（故障相本有 _fSpC := fTempC）；准予入库，BLOCK 0，挂 M1/M2/M3 + 行数收支待披露"
 }
}"""

i = s.rfind("}")
head = s[:i].rstrip()          # 以 ']' 结尾（exempt 数组）
assert head.endswith("]"), head[-40:]
new = head + ",\r\n" + REGATE

d = json.loads(new)
assert d["rows"] == old_rows, "既有 rows 被改动"
assert hashlib.sha256(json.dumps(d["rows"], ensure_ascii=False, sort_keys=True).encode()).hexdigest() == old_rows_hash
io.open(P, "w", encoding="utf-8", newline="").write(new)

d2 = json.load(io.open(P, encoding="utf-8"))
print("keys:", list(d2.keys()))
print("rows 未改动:", d2["rows"] == old_rows, "| rows 数:", len(d2["rows"]))
print("regate.files:", [(f["file"], f["verdict"], f["rc"], f["defect_confirmed"], f["fix_ok"]) for f in d2["regate"]["files"]])
print("落盘字节:", len(io.open(P, encoding="utf-8", newline="").read()))
