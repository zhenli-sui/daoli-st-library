import io, os, re, json

LIB = r"C:\Library"
TOTAL, SFT, VER, LINES = 2329, 2368, "v2.93.0", 383621

# ---------- README ----------
p = os.path.join(LIB, "README.md")
s = io.open(p, encoding="utf-8").read()
s = s.replace("Total%20Components-2285%20%2F%2010%2C000-blue",
              "Total%20Components-2329%20%2F%2010%2C000-blue")
s = s.replace("SFT%20Corpus-2324%20records-informational",
              "SFT%20Corpus-2368%20records-informational")
s = re.sub(r"\*\*Total Components: 2,285 / 10,000 \(22\.85%\)\*\*",
           "**Total Components: 2,329 / 10,000 (23.29%)**", s)
s = s.replace("**Version: v2.92.0**", "**Version: v2.93.0**")
s = s.replace("**SFT 语料: 2,324 条**", "**SFT 语料: 2,368 条**")
s = re.sub(r"\*\*全库约 [\d,]+ 行（磁盘 \.st 实测口径）\*\*",
           "**全库约 383,621 行（磁盘 .st 实测口径）**", s)
io.open(p, "w", encoding="utf-8").write(s)
print("README updated:", "2329" in s, "2368" in s, "v2.93.0" in s)

# ---------- CHANGELOG ----------
p = os.path.join(LIB, "CHANGELOG.md")
s = io.open(p, encoding="utf-8").read()
entry = """## v2.93.0 — R103 连铸结晶器/SMT/沥青混合料/空分ASU/真空制盐 五族（2026-12-01 · SH-R103）

- **产出 44 件**（复杂 C4 8 / 简单 36），4 整族×10 + 1 微型族×4：连铸结晶器非正弦振动与二冷水量（DL_Motion）、SMT 表面贴装（DL_Motion）、沥青混合料配合比与马歇尔指标（DL_Algo）、空分装置深冷精馏与膨胀机 ASU（DL_Process）、真空制盐蒸发结晶（DL_Base）。总库 2,285 → **2,329**（23.29%），SFT 2,324 → **2,368**，新增 10,638 行。
- **质量**：L1 44/44、L2 44/44（串行 `--no-cache` jobs=1，0.370 s/件，16.26 s 全长）；拒收 0 / 豁免 0 / 未验证 0；三道去重命中 0；数值回代 12 件 65 组数字，最大偏差 0.000%。
- **L2 自证（防假 PASS）**：因 0.36 s/件 与 R102 实测 3.66 s/件 相差 10 倍，主控独立直调 `plc.exe --check`（stub + 22 接口桩）复现 3 件 rc=0，负向对照 3/3 被捕获；WS-04 独立复跑 44/44 + 负向对照 5/5。**结论：本批速率为真，非 11-25 那种「桩替代假 PASS」。**
- **★ 机检真伪裁定（关键口径）**：`r19_gate` BLOCK 0 / MAJOR 51 条（38 件），WS-04 与 WS-05 双独立裁定**真缺陷仅 1 条，误报 50 条（真阳性率 0.2%）**。误报根因是系统性的：① `\\b名字\\s*:=` 匹配不到 `afXxx[i] :=`，数组出口一律误判「未改写」；② 预置豁免被 `early_return` 锁死，本批「无 RETURN 的统一裁决式」不享受；③ 故障分支截取用首个 `END_IF`、条件段只回溯 400 字符。
- **真缺陷 1 件（双独立收敛同一行）**：`FB_DL_CasterWidthRampSeq:393` 故障分支 `afNarrowFaceSp[i] := afNarrowFacePos[i]` 直写**原始入参**，而该入参正是 L190-192 入参闸的判定对象 → NaN/Inf 时 `_bFin:=FALSE` 恰入本分支，未过闸 NaN 原样下发四个面给定出口。改为 `:= _afSpTmp[i]`（段 1 L140 预置 0.0、L373-374 已双判），返修后 L2 复裁 PASS 入库。
- **WS-01 族级换域**：F2 原定「轮胎硫化」实测 `tirecure` 命中 10（`FB_DL_TireCurePressSeq` 八相状态机 + 力/胶囊两件逐一对上原定 4 个核心工艺面）→ 判族级饱和，**整族换域为 SMT 表面贴装**（族根全 0），分类/件数/复杂度配额不变，不靠改名硬塞。
- **WS-03 自查修 10 处**：罐位锁存解除不可达、`_bFull : =` 声明笔误、上下界标签错位、相推进计数每拍累加、温度补偿用全量偏差、`_afSpTmp` 变址改显式分支、速率判据 K/h 写成 K/拍、CASE ELSE 越界自赋值、排放窗口每拍重复装载等。
- **三方对账**：registry **2,329** ≡ 磁盘 .st **2,329**，双向差集 0/0；JSONL **2,368**（+39 R70 遗留恒定）。分类 Base 270 / MathData 483 / Algo 262 / Device 392 / Motion 254 / Process 668。
- 全轮 55 分钟（超 48′ 硬切 7′，归因：机检误报排查 14′ + 主控 L2 自证 4′ + WS-03 超行数预算 47%）；全原生零兜底；S2 未触发（队列可用 303 条）。
- **目标数学（第 21 次提请）**：缺口 2,671 / 6 天 = 445 件/日；单轮实测 55′ → 12 轮/日物理不成立，12-06 破 5,000 不可达。建议下修 4,300~4,500 或截止推 12-15。

"""
s = entry + s
io.open(p, "w", encoding="utf-8").write(s)
print("CHANGELOG prepended")

# ---------- ROADMAP ----------
p = os.path.join(LIB, "ROADMAP.md")
if os.path.exists(p):
    s = io.open(p, encoding="utf-8").read()
    block = """## R103 小结（2026-12-01 · SH-R103）

- 入库 44 件（C4 8 / 简单 36），总库 2,285 → **2,329**（23.29%），SFT 2,368，+10,638 行。
- 五族：连铸结晶器非正弦振动与二冷 / SMT 表面贴装 / 沥青混合料配合比 / 空分深冷 ASU / 真空制盐结晶。
- 质量：L1 44/44、L2 44/44（jobs=1，0.370 s/件）、机检真阳性 0.2%（51 条告警 1 真）、回代 12 件 0 偏差、拒收 0。
- 真缺陷 1 件（CasterWidthRampSeq:393 故障分支直写原始入参）→ 返修入库；WS-04/WS-05 双独立收敛。

### R104 待办（P0，3 项）
1. `FB_DL_CasterStartCastSeq:269` 码 7812 双语义双级别 → 新增码位 7832「起步重试耗尽」并同步码表。
2. `FB_DL_SmtFeederBankGuard:172` 按 `_abErrLat`/`_abTapeLat` 分流 7882（供料机构故障）/ 7881（位号级报警）。
3. **AU-01 机检加 R22 范式识别**：支持数组元素出口（`afXxx[i] :=`）+ 无 RETURN 的统一裁决式豁免 + 故障分支截取不再用首个 `END_IF`。

### R104 待办（P1）
4. 52 个死码位清账（25 件）：头注码表每一码必须在正文有赋值点，反之亦然，脚本机检。
5. WS-03 落盘前强制「码表-实现机器校验」，堵住「注释声明→实现缩水」第四次复发。

"""
    if "## R103 小结" not in s:
        s = block + s
        io.open(p, "w", encoding="utf-8").write(s)
        print("ROADMAP prepended")

# ---------- AGENT_EVOLUTION_LOG ----------
p = os.path.join(LIB, "AGENT_EVOLUTION_LOG.md")
evo = """## R103（2026-12-01 · SH-R103）进化条目

- **DIRECTOR R806**：班次在 T+48′ 硬切时，若真缺陷为「单行级」且 S4/S5 已双独立收敛同一行，**主控直改优于召唤 WS-06**（本轮 S6 未派工，省 3~5′，且未降低标准）。判定门槛：行数 ≤3 且修法唯一。
- **DIRECTOR R807**：机检告警必须做「真阳性率」统计并写进战报。本轮 0.2%（51 条 1 真）→ 下轮起低于 5% 时改为抽样 30% 判真伪，把省下的 10′ 还给质量链。
- **DIRECTOR R808**：族级饱和判据要覆盖**组合词根**。本轮 F2「轮胎硫化」若只查 `vulcaniz`（=0）会误判为真空域，实测 `tirecure`=10 已饱和；`<工艺根>cure/<根>press` 这类组合必须一起查。
- **PLC R787**：故障分支内**禁止引用 VAR_INPUT 原始值**。若该入参正是入参闸的判定对象，则「入参非法」恰好把流程导入该分支，未过闸的 NaN/Inf 被原样下发——比原缺陷更隐蔽（本轮 CasterWidthRampSeq:393 即此型）。故障分支只能取「已过闸的意图量」或常量安全值。
- **PLC R788**：`_bOutFin` 类出口总闸必须**枚举全部出口写源**。只覆盖主计算路径的闸，会被故障分支的旁路写点绕过。
- **COMPILE R792**：`l2_check.py` 单件耗时是**可信度指标**。0.35 s/件 与历史 3.66 s/件 差 10 倍时必须独立复现再采信——历史上「假 FAIL」（路径不可解析静默计 FAIL）与「假 PASS」（桩替代）各出过一次，两次都是靠速率异常先起疑。
- **COMPILE R793**：负向对照必须每次跑，且至少覆盖「结构破坏 / 类型未定义 / 赋值符破坏」三类。本轮 3/3 + WS-04 5/5 全命中，闸未空转才有资格出 PASS 结论。
- **QA R801**：码表双语义是**运维级缺陷**而非 MINOR——同一码 `7812` 既是「信息级：拉速偏低」又是「故障级：重试耗尽」且后者置 `_bFaultLatch`，现场按码排故会误判。建议升 MAJOR 并纳入机检。
- **QA R802**：审校「必查项」要求即使判无缺陷也必须给「查了哪几件、依据是什么」，可有效防止「未发现问题」式空结论。本轮 5 类必查项全部带行号证据。
- **OSS R790**：队列 319 条 / 可用 303，绿区占比 74%，但**当日新增候选 0**（06:00 采集任务仍未落地调度）。供料已进入枯竭期，垂直工艺族自研原创是当前唯一可靠来源，溯源 KPI 应正式豁免或改口径。

游标：DIRECTOR → R808 ｜ PLC → R788 ｜ COMPILE → R793 ｜ OSS → R790 ｜ QA → R802

"""
p2 = p
s = io.open(p2, encoding="utf-8").read()
if "R103（2026-12-01 · SH-R103）" not in s:
    s = s + "\n" + evo
    io.open(p2, "w", encoding="utf-8").write(s)
    print("EVOLOG appended")

print("done")
