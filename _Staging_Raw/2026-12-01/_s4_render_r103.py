# -*- coding: utf-8 -*-
"""由 S4_EVIDENCE_R103.json 渲染 S4_VERDICT_R103.md（逐条真伪表）"""
import json, os, collections

STG = r"C:\Library\_Staging_Raw\2026-12-01"
e = json.load(open(os.path.join(STG, "S4_EVIDENCE_R103.json"), encoding="utf-8"))

L = []
A = L.append
A("# S4_VERDICT_R103 ｜ 编译闸门官裁决书")
A("")
A("- 席位：S4 编译闸门官（dlf-gatekeeper）／产线 LINE-A ／ WS-04-GATE")
A("- 班次/工单：SH-R103 ／ WO-R103")
A("- 对象：44 件新增件（DL_Motion 20 / DL_Algo 10 / DL_Process 10 / DL_Base 4）")
A("- 权限边界：**只裁决，不改任何业务代码**；本席未修改、未新建、未删除任何 `.st` 文件")
A("")
A("## 一、结论（分层报，不合并）")
A("")
A("| 层 | 工具 | 通过/总数 | 失败 | 备注 |")
A("|---|---|---|---|---|")
A("| L1 静态门 | `dl_gate.py`（本席自跑，`--selftest` 先 PASS） | **44 / 44** | 0 | BLOCK 0 / MAJOR 0；MINOR、WARN 不阻断 |")
A("| L2 真编译门 | `l2_check.py --no-cache --jobs 1` | **44 / 44** | 0 | 墙钟 16.26 s，单件 0.370 s，rc=0 |")
A("| L3 向量门 | `vector_runner` | **0 / 44**（未执行） | — | `C:\\Library\\_TESTS` 内本批 0 件向量；**本轮 PASS 不构成运行期行为认证** |")
A("")
A("**综合裁决：PASS 43 件 ／ FAIL 1 件 ／ EXEMPT 0 件（分母 44，无剔除、无豁免）**")
A("")
A("## 二、L2 独立复裁（本席实跑，不采信自述）")
A("")
A("```")
A("python C:\\Library\\_tools\\l2_check.py <44 个绝对路径> --no-cache --jobs 1 \\")
A("       --out C:\\Library\\_Staging_Raw\\2026-12-01\\_l2_R103_S4.json")
A("→ 接口预筛: 可用 22 / 排除 0 | 并行 1 进程 | 缓存 重建")
A("→ PASS=44 FAIL=0 TOTAL=44 ；rc=0 ；墙钟 16.26 s ；单件 0.370 s")
A("```")
A("")
A("- 与主控 `44/44 PASS，15.7 s` **一致**，差异在测量口径（16.26 s 含解释器启动与 22 个接口桩重建），非结果差异。")
A("- **过程如实披露**：本席第一次 CLI 调用曾得到 `PASS=1 FAIL=43`。查明为**本席调用侧缺陷**——路径清单经 `tr`\\*\\*换行转空格时残留 CR（`...\\r`）\\*\\*，43 个目标路径带 `\\r` 后不存在，plc.exe 静默 rc=1、stderr 为空。改用 Python 直传 argv 后 44/44 PASS。**该次 43 FAIL 系工具链误用，不得计入任何统计，也不得据以指控主控。**")
A("- 未使用 `--jobs>1`；缓存已用 `--no-cache` 强制重建（`缓存 重建` 已见输出）。")
A("")
A("### 负向对照（闸是否空转）")
A("")
A("| # | 投毒方式 | 变异生效 | L2 捕获 | 错误码 |")
A("|---|---|---|---|---|")
rows = [("no_end_if", "删首个 END_IF", "E006 Missing expected Token"),
        ("undeclared_symbol", "END_VAR 后插入未声明符号赋值", "E007 expected expression"),
        ("no_end_var", "删首个 END_VAR", "E007 expected KeywordEndVar"),
        ("assign_token_poison", "首个 := 改 =>", "E007 expected KeywordSemicolon"),
        ("no_end_method", "FC 内插入不闭合 METHOD", "E001 Methods cannot be declared in a Function")]
for i, (k, d, c) in enumerate(rows, 1):
    A("| %d | `%s`（%s） | 是 | **命中** | %s |" % (i, k, d, c))
A("")
A("**负向对照命中率 5/5**，闸未空转。（副本写入 `_neg_s4/`，未触碰原文件）")
A("")
A("## 三、AU-01 机检 61 条 MAJOR 逐条真伪判定")
A("")
A("> 口径校正：主控报「MAJOR 38」实为**件数**；按码相加 `R19_EXIT_FROZEN 33 + R19_NF_UNGUARDED 17 + R21_NO_SAFE_INIT 11 = 61 条`，与本席机读 `_gate_R103.json` 完全一致。下表逐条覆盖 61 条。")
A("")
A("| 件数 | 条数 | 真缺陷 | 误报 |")
A("|---|---|---|---|")
A("| 38（含 BLOCK 0） | 61 | **1** | **60** |")
A("")

byf = collections.OrderedDict()
for it in e["items"]:
    byf.setdefault(it["file"], []).append(it)

for f, its in byf.items():
    td = [x for x in its if x["judge"] == "true_defect"]
    fp = [x for x in its if x["judge"] == "false_positive"]
    A("### %s ｜ 判定 %d 条（真缺陷 %d ／ 误报 %d）" % (f, len(its), len(td), len(fp)))
    A("")
    A("| # | 机检码 | 机检行 | 真伪 | 证据行 | 判定依据 |")
    A("|---|---|---|---|---|---|")
    for j, x in enumerate(its, 1):
        tag = "**真缺陷**" if x["judge"] == "true_defect" else "误报"
        A("| %d | %s | L%d | %s | %s | %s |" % (j, x["code"], x["line"], tag,
                                                 x["evidence_lines"], x["basis"]))
    A("")

A("## 四、真缺陷清单（行号级，直接派 S6）")
A("")
A("| 文件 | 行号 | 错误码 | 事实 | 一行修法 |")
A("|---|---|---|---|---|")
for f, v in e["per_file"].items():
    for x in v["fail"]:
        A("| `%s` | **L%d** | %s | %s | %s |" % (f, x["line"], x["code"], x["detail"], x["fix"]))
A("")
A("说明：该条的**机检结论方向正确、但依据写错**（机检称「故障分支未改写出口、闸前无预置」——事实上 L139 有预置、L393 有写；真正的问题是**写进去的值不是安全值**，而是取自被判为可能非有限的入参数组）。本席按 R19 第三集合口径改判为真缺陷，不因机检理由错误而放过。")
A("")
A("## 五、系统性发现（同一码 ≥3 件 → 单列根因）")
A("")
for s in e["systemic"]:
    A("### %s ｜ %d 条 ｜ 真缺陷 %d ／ 误报 %d" % (s["rule"], s["count"], s["true_defect"], s["false_positive"]))
    A("")
    A("- **根因**（`C:\\Library\\_tools\\r19_gate.py`，只读核查，本席未改动）：%s" % s["root_cause"])
    A("- **修法建议**：%s" % s["fix"])
    A("")
A("共性结论：**本批 44 件统一采用「段1 安全预置 → 段2/3 入参闸 → 段4 只算意图 → 段5 出口集闸 → 段6 唯一裁决写出口」的 R22 范式**。机检三条判据（EXIT_FROZEN / NF_UNGUARDED / NO_SAFE_INIT）全部按「单点 IF + 标量名」的旧范式编写，对这套范式的三处结构性盲区（数组下标、段间预置、统一裁决 vs 早期 RETURN）逐条命中，因此 60/61 为系统性误报，而非散点噪声。")
A("")
A("## 六、纪律声明")
A("")
A("- 分母：44 件全部保留在分母内，**未剔除任何一件**，**无豁免件**（EXEMPT 0）。")
A("- 本席耗时与规模数字均为实测（16.26 s / 44 件 = 0.370 s/件），未估算；第一次异常结果亦如实披露。")
A("- 未修改任何业务代码、registry、JSONL、文档；只读与本轮裁决产物写入 `_Staging_Raw/2026-12-01/`。")
A("- L2 结论仅代表**编译通过**；R19/R20 类语义安全由机检 + 本席逐条判真伪承担，L3 未覆盖（见第一节）。")
A("")
A("## 七、下游接口")
A("")
A("- **S0**：可按本结论入库 43 件；`DL_Motion/FB_DL_CasterWidthRampSeq.st` **必须隔离**，不得入 JSONL。")
A("- **S6**：只接 1 件（`FB_DL_CasterWidthRampSeq.st` L393）。修完回本席 `--no-cache` 复裁，缓存命中不作证据。")
A("- **AU-01**：建议按第五节修 `r19_gate.py` 三条判据后重跑本批，预期 MAJOR 由 61 降到 1。")
A("")

open(os.path.join(STG, "S4_VERDICT_R103.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
print("written S4_VERDICT_R103.md  lines=%d" % len(L))
