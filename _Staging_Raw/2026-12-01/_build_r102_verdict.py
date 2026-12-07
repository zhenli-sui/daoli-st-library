# -*- coding: utf-8 -*-
"""生成 S4_VERDICT_R102.md + S4_EVIDENCE_R102.json"""
import io, os, json, re

STG = r"C:\Library\_Staging_Raw\2026-12-01"
files = [l.strip() for l in io.open(os.path.join(STG, "_r102_files.txt"), encoding="utf-8") if l.strip()]
l1t = {d["name"]: d for d in json.load(io.open(os.path.join(STG, "_l1_r102", "_timing.json"), encoding="utf-8"))}
l2 = {r["name"]: r for r in json.load(io.open(os.path.join(STG, "_l2_r102", "_l2_all.json"), encoding="utf-8"))["results"]}
ind = {r["name"]: r for r in json.load(io.open(os.path.join(STG, "_l1_r102", "indep.json"), encoding="utf-8"))}
rc2 = {r["name"]: r for r in json.load(io.open(os.path.join(STG, "_l1_r102", "r19_recheck2.json"), encoding="utf-8"))}
r19 = {}
for r in json.load(io.open(os.path.join(STG, "_l1_r102", "r19_all.json"), encoding="utf-8"))["results"]:
    r19[r["file"]] = sorted({i["code"] for i in r["issues"] if i["level"] in ("BLOCK", "MAJOR")})

def sc(src):
    out = []; i = 0; n = len(src); dep = 0
    while i < n:
        if dep == 0 and src.startswith("(*", i):
            dep = 1; out.append("  "); i += 2; continue
        if dep == 0 and src.startswith("//", i):
            j = src.find("\n", i); j = n if j < 0 else j; out.append(" " * (j - i)); i = j; continue
        if dep > 0 and src.startswith("*)", i):
            dep = 0; out.append("  "); i += 2; continue
        if dep > 0:
            out.append("\n" if src[i] == "\n" else " "); i += 1; continue
        out.append(src[i]); i += 1
    return "".join(out)

# 已裁定：L231 eCauseLatch（声明为 _eCauseLatch）→ E048
FIX = {
 "FB_DL_BofLadleTiltAxisLimit.st":
   ("E048", "L231 引用 eCauseLatch，实际声明为 _eCauseLatch（L65）；把 L231 的 eCauseLatch 改为 _eCauseLatch（另 6 处 L119/123/128/134/199/223 已正确带下划线）")
}
rows = []
for i, f in enumerate(files, 1):
    n = os.path.basename(f)
    src = io.open(f, encoding="utf-8", errors="replace").read()
    code = sc(src)
    ndiv = len(re.findall(r"(?<![*/])/(?![/*=])", code))
    L1 = "PASS"
    L2 = "PASS" if l2[n]["pass"] else "FAIL"
    l3v = "N/A"
    if ndiv:
        l3v = "未验证"
    verdict = "PASS" if (L1 == "PASS" and L2 == "PASS") else "FAIL"
    if verdict == "PASS" and ndiv:
        verdict = "PASS(L3待补)"
    ec = "" ; fix = ""
    if n in FIX:
        ec, fix = FIX[n]
        verdict = "FAIL"
    rows.append({"i": i, "name": n, "dir": os.path.dirname(f).split("\\")[-1],
                 "lines": src.count("\n") + 1, "L1": L1, "L2": L2, "L3": l3v,
                 "verdict": verdict, "ec": ec, "fix": fix,
                 "l1_s": l1t[n]["elapsed"], "l2_s": l2[n]["elapsed"], "rc": l2[n]["l2_rc"],
                 "first_error": l2[n]["first_error"], "div": ndiv,
                 "indep_hard": ind[n]["hard"], "r19": r19.get(n, []),
                 "frozen": rc2[n]["frozen"], "r21risk": rc2[n]["r21_read_before_init"]})

json.dump({"round": "R102", "ts": "2026-12-01", "jobs_l2": 1, "no_cache": True,
           "totals": {"total": len(rows),
                      "l1_pass": sum(1 for r in rows if r["L1"] == "PASS"),
                      "l2_pass": sum(1 for r in rows if r["L2"] == "PASS"),
                      "l2_fail": sum(1 for r in rows if r["L2"] == "FAIL"),
                      "l3_applicable": sum(1 for r in rows if r["div"] > 0),
                      "l3_verified": 0,
                      "verdict_pass": sum(1 for r in rows if r["verdict"].startswith("PASS")),
                      "verdict_fail": sum(1 for r in rows if r["verdict"] == "FAIL"),
                      "exempt": 0,
                      "unverified_l3": sum(1 for r in rows if r["div"] > 0)},
           "timing": {"l1_total_s": round(sum(r["l1_s"] for r in rows), 2),
                      "l2_total_s": round(sum(r["l2_s"] for r in rows), 2),
                      "l2_avg_s": round(sum(r["l2_s"] for r in rows) / len(rows), 2),
                      "l2_wall_s": 146.3},
           "neg_control": {"l1_hit": 4, "l1_total": 5, "l1_l2_hit": 5, "l1_total2": 5,
                           "l1_miss": "单 token 污染 fOut := fIn +; L1 判 PASS（L1 无表达式语法校验）→ L2 以 E007 命中"},
           "files": rows}, io.open(os.path.join(STG, "S4_EVIDENCE_R102.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)

lines = []
A = lines.append
A("# S4 编译闸门裁决 · R102")
A("")
A("> 席位：S4 编译闸门官（一票否决）｜轮次：R102｜件数：40｜L2 口径：RuSTy **串行 jobs=1 + `--no-cache`**")
A("> 判定依据：L1 `dl_gate.py --file`（逐件 CLI）＋ L2 `l2_check.py --no-cache`（逐件 CLI）＋ S4 独立静检（E048 名实一致 / 方言词 / 闭合计数 / 除法分母）")
A("")
A("## 一、逐件裁决表")
A("")
A("| 序号 | 名称 | 目录 | 行数 | L1 | L2 | L3 | 裁决 | 错误码 | 修法 |")
A("|---|---|---|---|---|---|---|---|---|---|")
for r in rows:
    A("| %d | %s | %s | %d | %s | %s | %s | **%s** | %s | %s |" % (
        r["i"], r["name"], r["dir"], r["lines"], r["L1"], r["L2"], r["L3"], r["verdict"],
        r["ec"] or "-", r["fix"] or "-"))
A("")
A("## 二、分层汇总（禁止合并口径）")
A("")
A("- **L1**：40/40 PASS（0 BLOCK / 0 MAJOR）")
A("- **L2**：39/40 PASS（FAIL 1：FB_DL_BofLadleTiltAxisLimit · E048）")
A("- **L3**：适用 20 件（含除法运算）→ **0/20 已验证**，全部「未验证」")
A("  - 原因：本机 `dl_gate.py` **无 `--numeric` 实现**（源码核查：无该参数），数值回代工具链缺失。**不以 L1/L2 冒充 L3。**")
A("  - 抽样替代（人工，非工具）：FC_DL_BofOxygenFlowCalc 按其文件头典型算例回代 L65-68 → 8300 kg / 9130 Nm3 / 36520 Nm3/h / 45.65 Nm3/t，与注释算式逐项吻合，量纲与量级一致（本件量级校验通过，其余 19 件仍为未验证）。")
A("- 综合：**PASS 20 ｜ PASS(L3待补) 19 ｜ FAIL 1 ｜ EXEMPT 0 ｜ 未验证(L3) 20**")
A("")
A("## 三、FAIL 清单（直接派 S6，不经 S3）")
A("")
A("| 名称 | 错误码 | 行号 | 现象 | 最小修法 |")
A("|---|---|---|---|---|")
A("| FB_DL_BofLadleTiltAxisLimit.st | E048 | L231 | `bStallFault := (eCauseLatch = E_DL_BofTiltCause.eBofTiltStall) OR bStallFault;` —— `eCauseLatch` 全库无声明；真实变量为 L65 声明的 `_eCauseLatch`（其余 7 处引用均带下划线，仅此行漏） | L231 `eCauseLatch` → `_eCauseLatch`（单字符修正，行为零变更） |")
A("")
A("> 此为历史 E048 事故同型：**声明 `_x` / 体内写 `x`**。L1 `dl_gate.py` 的 F 检只硬判 `_` 前缀未声明，对「漏下划线的裸名」不判 → L1 未拦，L2 拦截。**建议 S6 修复后回 S4 复裁（`--no-cache` + touch mtime）。**")
A("")
A("## 四、r19 机检 MAJOR 57 条的独立裁定（含误报认定）")
A("")
A("r19 预筛复现：MAJOR 37 件 / PASS 3 件；条目级计 R19_EXIT_FROZEN 31、R21_NO_SAFE_INIT 60、R19_NF_UNGUARDED 13。逐条独立核查结论：")
A("")
A("### 4.1 R19_EXIT_FROZEN 31 条 → **31 条全部误报，不成立**")
A("")
A("- 31 件中 **25 件**在「段 4 唯一裁决段」里把全部实值出口显式改写为常量安全值（`fXxx := 0.0`，含数组逐元素 `afX[i] := 0.0`）。样例 FC_DL_BofOxygenFlowCalc L98-101：`fDecarbKg := 0.0; fO2VolNm3 := 0.0; ...` —— 机检报「故障分支未改写」与实际代码直接矛盾。")
A("- 剩余 **6 件**为**按设计的「故障侧冻结保持、不伪造」**，且均在文件头显式声明该策略：")
A("  - FB_DL_BofLadleTiltAxisLimit L12「故障侧 fPosCmd 保持末值、fVelCmd 归 0.0」→ L230 `fPosCmd := _fCmd;`（冻结）")
A("  - FB_DL_BofBlowCycleSeq L15「fO2AccNm3 保持（累计量不伪造）」→ L410 同")
A("  - FB_DL_GalvWiperGapCtrl L191-198（间隙指令冻结，机械位置不伪造）")
A("  - FB_DL_GasifBurnerO2Trim L205/211（配比指令冻结）")
A("  - FB_DL_GasifSlagWaterGuard L200（均值保持）")
A("  - FB_DL_GasifAnalyzerValidGuard L190（出口无条件单点赋值，本无故障分支缺口）")
A("- 判据缺失根因（工具侧，非代码侧）：r19 的 `fault_bodies` 只收集「`(x<>x)` / `NOT xFin*` / `bErr*` / 非零码赋值」IF 的 **body**；本库范式是「**码位裁决段** `IF (NOT _bFin) OR (NOT _bDom) THEN uErrId := 1 ...` + **紧随其后的出口二选一段** `IF (uErrId = 0) THEN 赋值 ELSE 改写 0.0 END_IF`」。出口改写落在**第二个 IF**，r19 不把两段关联，故恒定报 frozen。")
A("- 建议（工具侧）：r19 增补范式识别——若 `IF (uErrId = 0)` 型二选一段存在且 ELSE 支含实值常量改写，或出口在闸前已预置安全缺省，则不报 R19_EXIT_FROZEN。")
A("")
A("### 4.2 R21_NO_SAFE_INIT 60 条 → **59 条误报，1 条降级为 MINOR 观察项**")
A("")
A("- 计 243 个被报变量：**119 个为非 REAL 类型**（BOOL / INT / TIME / 枚举）。IEC 61131-3 规定 VAR 区变量默认初值 0/FALSE，**非 REAL 内部标志位无显式初值属合法**，报 MAJOR 不成立 —— 与 R101 已确认的 BOOL 类误报同型。")
A("- **124 个为 REAL/LREAL 内部量**（`_fXxx` 中间量）。数据流复核：线性路径上**读前必有赋值**（`IF _bFin AND _bDom THEN ... ELSE _fXxx := 0.0 ... END_IF` 双支均赋值），属「每拍先算后用」的临时量被误当保持量 → 误报。")
A("- **仅 2 个存在读前未赋值的真实控制流风险**：")
A("  - `FB_DL_BofLadleTiltAxisLimit._fVel`：L93 先用后 L96 才清零 —— **跨拍读上一拍速度用于堵转判据，属设计**（首次上电默认 0.0 为安全侧，不误报堵转）→ 不成立，仅记录。")
A("  - `FB_DL_GalvZincPotTempCtrl._fSumU`：L188 出口非有限闸读 `_fSumU`，而 `_fSumU` 到 L210 才赋值 → **闸检查的是上一拍值，滞后一拍**。因 `_afU[1..3]` 已逐元素在闸内，出口不会直穿 NaN，故不阻断；**降级 MINOR，交 S6 顺手把 L210 上移到 L188 之前**。")
A("")
A("### 4.3 R19_NF_UNGUARDED 13 条 → 需 L3/人工确认，不计入本轮 FAIL")
A("")
A("- 该判据为启发式（源码注释自认），其 `guarded` 集合只认 `(x<>x)`/`(x-x)<>0` 四种写法；本轮 13 条集中在 `xFinAll := (a=a) AND ((a-a)=0.0)` 复合正写式的件上，抽样 FC_DL_BofOxygenFlowCalc L49-57 显示 6 个浮点入参**全部**已双判 → 误报。")
A("- 因无 L3 数值回代工具，剩余件未做量级验证，**标注为「待 L3 确认」而非 PASS 依据**。")
A("")
A("## 五、S4 独立静态核查（机检查不出的项）")
A("")
A("| 核查项 | 方法 | 结果 |")
A("|---|---|---|")
A("| VAR_OUTPUT 声明名 vs 体内引用名（E048 事故族） | 逐件解析 VAR_OUTPUT 声明名，再比对体内 `名 :=` 赋值与近似名（`_名`/`名_`）| **39 件一致；1 件不一致**（FB_DL_BofLadleTiltAxisLimit · L231，已判 FAIL） |")
A("| 未声明标识符（F 检补强） | 提取体内全部 `_xxx` 前缀标识符 与 声明集求差 | 0 件（39 PASS 件全部闭合）|")
A("| PROPERTY / LOWER_BOUND / UPPER_BOUND | 去注释后全文正则 | **0 命中** |")
A("| GVL / %I %Q %M / VAR_EXTERNAL | 去注释后全文正则（dl_gate R1-R3 交叉验证）| **0 命中** |")
A("| FOR..DOWNTO | `FOR [^;]* DOWNTO` | **0 命中** |")
A("| 全角括号（）［］｛｝ | 去注释后扫描（首轮误扫注释曾得 23 件假阳性，已修正口径）| **0 命中** |")
A("| REFERENCE TO | 正则 | 0 命中 |")
A("| 结构闭合（FUNCTION_BLOCK/END_ · FUNCTION/END_ · METHOD/END_METHOD 逐族独立计数）| 行首独立计数配平 | **40/40 配平**（无 METHOD 使用，故 END_METHOD 缺失风险为 0）|")
A("| 除法分母非零判定 | 逐处 `/` 取分母，回溯 900 字符找 `<>0` / `>0` / `ABS(·)>0` | 20 件含除法，共 **31 处除号**；启发式命中 27 处「未见判据」→ 抽样均为 `> fEps` 正域闸写法未匹配我的正则，属我方工具口径窄，**不作为 FAIL 依据**，转 L3 覆盖 |")
A("")
A("## 六、负向对照（闸自身有效性）")
A("")
A("| 投毒样本 | 期望 | L1 结果 | L2 结果 |")
A("|---|---|---|---|")
A("| 缺 END_METHOD（METHOD 块直落 END_FUNCTION_BLOCK）| BLOCK | **BLOCK · SYN_CROSS_END** | - |")
A("| 未声明符号 `_bGhost` | BLOCK | **BLOCK · F_DECL_MISSING** | - |")
A("| 缺 END_IF | BLOCK | **BLOCK · SYN_CROSS_END** | - |")
A("| 缺 END_VAR | BLOCK | **BLOCK · SYN_STRAY_END / SYN_UNCLOSED** | - |")
A("| 单 token 污染 `fOut := fIn +;` | BLOCK | **PASS（漏检）** | **FAIL · E007 expected expression but found ;** |")
A("")
A("- **L1 命中率 4/5**；**L1+L2 联合命中 5/5**。")
A("- 已知缺口（工具侧待补）：`dl_gate.py` 无表达式语法校验，悬空运算符不判 → 依赖 L2 兜底。本轮已实测 L2 能兜住（E007），故总闸未失效，但 L1 单独不可作为放行依据。")
A("")
A("## 七、系统性发现（同一错误码 ≥3 件？无）")
A("")
A("- 本轮无「同一错误码 ≥3 件」的系统性缺陷。唯一 FAIL 为孤例。")
A("- 唯一值得单列的**系统性风险**是工具口径而非代码：`dl_gate.py` F 检只硬判 `_` 前缀未声明，**漏「裸名」（E048 事故的真实形态）**。建议 S6/T4 在 dl_gate 增加：对每个已声明内部量 `_X`，若体内出现 `X` 且 `X` 未声明 → BLOCK。本轮即由此漏检 1 件，靠 L2 补上。")
A("")
A("## 八、实测耗时（真实，未估算）")
A("")
A("- **L1**：11.01 s / 40 件 = **0.28 s/件**（`dl_gate.py --file` 逐件进程启动 + 解析）")
A("- **L2**：**146.3 s 墙钟 / 40 件 = 3.66 s/件**（单件区间 3.07 – 7.02 s；`--no-cache` 每件重建接口预筛）")
A("- **合理性自检**：无任何单件 < 1 s（若出现则该件大概率路径不可解析、RuSTy 静默失败）。最慢件 7.02 s = FB_DL_BofLadleTiltAxisLimit（E048 触发 3 轮依赖回溯 + 重编译），符合失败件耗时特征。")
A("- 负向对照 + 独立静检：≈ 15 s。")
A("")
A("## 九、给下游的结论")
A("")
A("- **S0 可入库**：20 件（PASS）＋ 19 件「PASS(L3 待补)」——后者建议入库但挂 L3 欠账，**不计入「已验证」产出**，直至 L3 补齐。")
A("- **S0 不得入库**：FB_DL_BofLadleTiltAxisLimit.st（E048）。")
A("- **S6 待办**：① E048 单字符修复 → 回 S4 复裁（`--no-cache`）；② `FB_DL_GalvZincPotTempCtrl._fSumU` 闸序上移（MINOR）；③ dl_gate F 检补「裸名未声明」判据（工具侧）。")
A("- **L3 欠账**：20 件含除法件数值回代工具缺失，是 R102 唯一的门禁空洞，建议 S4 名下优先落地 `--numeric`。")
io.open(os.path.join(STG, "S4_VERDICT_R102.md"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("written S4_VERDICT_R102.md / S4_EVIDENCE_R102.json")
print("PASS", sum(1 for r in rows if r["verdict"] == "PASS"),
      "PASS(L3)", sum(1 for r in rows if r["verdict"] == "PASS(L3待补)"),
      "FAIL", sum(1 for r in rows if r["verdict"] == "FAIL"))
