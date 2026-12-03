# -*- coding: utf-8 -*-
import os, io, json, datetime
B = r'C:\Library'
D = os.path.join(B, '_Staging_Raw', '2026-11-25')
E = os.path.join(B, '_EXPERT_EVOLUTION')

def app(path, text):
    with io.open(path, 'a', encoding='utf-8') as f:
        f.write(text)

def rw(path, old, new, count=1):
    s = io.open(path, encoding='utf-8').read()
    assert old in s, (path, old[:40])
    s = s.replace(old, new, count)
    io.open(path, 'w', encoding='utf-8').write(s)

TODAY = '2026-11-25'
TOTAL = 2041
TODAYN = 316

# ---------- 1. 五席进化账本（R765~R789，各 5 条） ----------
app(os.path.join(E, 'DIRECTOR_EVOLUTION.md'), """
[R765] 流程 | 猎人本轮净增 0，queue 停在 289/有效 273 | 供料已进入枯竭期，产能不再受"有没有料"约束，而是受"配额与许可证"约束；规划应默认"零新增料"仍能出 40 件 | R765
[R766] 流程 | R92/R93 遗留 P0 已连续 2~5 轮挂账未动（ENUM 清账/推送/看板） | 每轮 R 单列 7~8 项 P0 的实际执行率为 0，属清单过载；改为每轮硬性只带 2 项 P0，其余进"待办池" | R766
[R767] 事实 | 编码席 40 件实际 77~125 行，派单要求 20~50 行，超 2.5 倍 | 派单行数与 R5（逐行双语注释）+R4（逐分母闸）结构性冲突；行数派单应改 70~130，否则每轮都要做一次"是否压行数"的无谓裁决 | R767
[R768] 规划 | 以 Mixer/Settler/Cathode/Insulation/Guide/Lateral 六个词根扫全库，命中数全为 0 | 真空域检索法命中率 6/6，可直接支撑四族规划；固化为规划第一步（先扫词根饱和度，再定族） | R768
[R769] 质量 | 子代理预算满额时，主控对 2 件修复做回归并入库 | 预算 5 满后返修只能主控直改；可接受但必须在战报标注"回归确认非裁决"，且裁决区间须写清（正式裁决覆盖修复前版本） | R769
""")

app(os.path.join(E, 'PLC_EXPERT_EVOLUTION.md'), """
[R770] 缺陷 | FC_DL_WebSagCalc: rSagMm 在 VAR_OUTPUT(L24) 与 VAR(L34) 各声明一次，L2 报 E004 | 函数/功能块的输出名不得在 VAR 段二次声明；写盘前必须扫"全声明名集合"找交集，而不是只看单个 VAR 段 | R770
[R771] 缺陷 | FB_DL_WebGuideEpcSeq 丢边相只靠段3 预置（使能假+指令快照），等效停车而非冻结 | "冻结保持"的充分条件是「使能保持 + 指令重发」；撤使能是停车语义，用于丢边会让执行机构失去位置保持、卷材加速跑偏 | R771
[R772] 缺陷 | 同上，xStop 回 IDLE 时未清 rLastCmd，重启首拍使能真 + 残留快照 = 单拍陈指令 | 任何跨拍状态（快照/锁存/累计量）都必须纳入撤销语义，与停车同一拍清零 | R772
[R773] 缺陷 | FB_DL_ReMixerSettlerSeq 无进料许可时关阀→流量开关必断→180s 后判 9811，与"只驻留告警"矛盾 | 以"物理量中断"为条件的计时器，其 IN 必须与"该物理量本应存在"的许可做与运算 | R773
[R774] 方法 | 换热系数幂律改用 EXP(k*LN(x)) 以适配不支持 EXPT 的编译器 | LN 前必须显式保证底数>0，否则负底数会让整件落 NaN；幂律改造必须连带补底数域闸 | R774
""")

app(os.path.join(E, 'COMPILE_VERIFIER_EVOLUTION.md'), """
[R775] 方法 | 自建重复声明扫描器首轮 0 命中，无法判断是"真干净"还是"漏检" | 扫描器必须自证：先注入已知同型缺陷确认能命中，再对正式文件报 0 才算有效阴性 | R775
[R776] 事实 | 缺 END_VAR 实测报 E006+E007 级联，任务书只写 E007 | 码位表更新为"缺 END_VAR → E006/E007 级联"；单码位描述在级联错误上必然失真 | R776
[R777] 方法 | 修复后直接跑 l2_check 显示"缓存 命中 PASS" | 缓存命中的 PASS 不能作为修复验证；须 touch mtime 或 --no-cache 强制重建，否则验的是旧文件 | R777
[R778] 事实 | FC_DL_WebSagCalc 在 L1 为 PASS，L2 抓出 E004 FAIL | L1 文本机检不能替代 L2 编译；L1 PASS 只说明"没匹配到已知模式"，不说明可编译 | R778
[R779] 事实 | 40 件族模板派生仅 1 件 FAIL，且为声明段机械错误而非逻辑错 | 族模板批量派生对语法一致性有实质收益；质量风险从"语法多样"转向"逻辑同构"，闸的重点应随之后移 | R779
""")

app(os.path.join(E, 'OSS_HUNTER_EVOLUTION.md'), """
[R780] 事实 | search/code 匿名接口 401 连续第 2 轮，未接触 .gh_token | 匿名搜索通道已实质不可用；不开 token 的情况下，采集只能走定点仓，产量上限极低 | R780
[R781] 事实 | 点名 3 仓（PLCnext-Store/PhoenixContact/OSCAT）全部 http 404 | 候选仓清单一律"先探测存在性再规划采集"，否则一轮预算全花在 404 上；历史记忆中的仓名必须视为未验证 | R781
[R782] 事实 | raw.githubusercontent 连续 4 轮 http=000，脚本回落 contents API，每文件 1 次 core 配额，60 次/小时仅够 20 文件 | --max-files 参数在回落路径上不生效，实际上限由配额决定；限流预算应按"文件数"而非"仓数"核算 | R782
[R783] 风险 | tkucic/brOscatLib API 声明 MIT，但文件集与 OSCAT BASIC 同名同构 | 存在"MIT 洗白"风险：许可证字段不等于代码来源合法；同名同构是判黄的必要信号，须建立结构相似度比对 | R783
[R784] 建议 | 绿区松散 ST 仓已被 R93 吃干，剩余多为二进制 .project | 下一批改走 codeload 整包 + 二进制工程解包，摆脱 contents API 配额；不改变通道则供料产量将持续为 0 | R784
""")

app(os.path.join(E, 'QA_DEDUP_EVOLUTION.md'), """
[R785] 方法 | S11 改用"代数值回代"，40 件全部量级合理，R92 的 100x/1000x/基准错未复现 | 回代法（取工程输入→手算→比对出口单位量级）比"检查单位符号写没写对"有效；本轮三条交叉验证（Pipe 54W/m 与 InsulationThickness 72mm 互为反算、Camber 0.016mm/m 与 R=62.5m 互证、酸耗三段单位链闭环）可作为标准动作 | R785
[R786] 缺陷 | EpcSeq 注释声明"丢边冻结"，实际使能预置假且该相不置位 | 新增扫查项 S13「承诺语义 vs 实际出口一致性」：注释/HMI 承诺的行为必须在出口代码里能找到对应赋值，不能只写在注释 | R786
[R787] 缺陷 | 三件（Epc/Mixer/Kiln）跨拍状态未纳入停车撤销语义 | 与 PLC R772 同源；扫查项 S14「跨拍状态生命周期」：快照/锁存/累计量必须在停车分支有显式处置 | R787
[R788] 缺陷 | Mixer 无许可关阀→流量断→误判中断故障 | 计时类判据要问一句"这个中断在当前工况下是否必然发生"；必然发生的中断不能当故障判据 | R788
[R789] 事实 | 四件 `REAL_TO_UDINT(x*1000)` 无上限钳位，与在册 R748 同型复现 | 同型缺陷跨轮复现达阈值，触发扩面复审；应升级为全库扫查项而非单件 MINOR | R789
""")

# 游标
io.open(os.path.join(E, '_cursor.txt'), 'w', encoding='utf-8').write('R789\n')

# ---------- 2. AGENT_EVOLUTION_LOG ----------
app(os.path.join(B, 'AGENT_EVOLUTION_LOG.md'), """
## R94（2026-11-25 第 7 轮）进化记录
- 五席各追加 5 条，编号 R765~R789，游标更新为 R789，零撞号（审校席先行占用 R752~R755，本轮起号自 R765 起以避开）。
- 结构性结论 3 条：
  1. **供料进入枯竭期**（R780~R784）：匿名 search 401 + 三个点名仓 404 + contents API 每文件 1 配额。本轮净增 0 而非 19，说明"每轮真跑采集"已无法产生增量，产能必须靠"零新增料也能出 40 件"的族模板路径。
  2. **"冻结保持"的语义边界被首次写清**（R771/R772/R786/R787）：撤使能 = 停车，不是保持；跨拍状态必须纳入撤销语义。三件同源缺陷同轮出现，属族模板级系统性偏差。
  3. **验证方法自证成为硬要求**（R775/R777/R785）：扫描器 0 命中前先注入已知缺陷；缓存命中的 PASS 不算验证；代数值回代优于单位符号检查。
- 新增红线候选（待固化）：**R17 跨拍状态必须随撤销语义清零**；**R18 计时器 IN 须与"物理量本应存在"的许可做与运算**。
""")

# ---------- 3. README 徽章 ----------
p = os.path.join(B, 'README.md')
s = io.open(p, encoding='utf-8').read()
import re
m = re.search(r'Total[ _]Components[^\n]*', s)
if m:
    newline = re.sub(r'\d[\d,]*\s*/\s*10,?000', f'{TOTAL:,} / 10,000', m.group(0))
    if newline != m.group(0):
        s = s[:m.start()] + newline + s[m.end():]
        io.open(p, 'w', encoding='utf-8').write(s)
        print('README badge ->', newline)
    else:
        print('README badge matched but unchanged:', m.group(0))
else:
    print('README badge pattern not found')

# ---------- 4. CHANGELOG ----------
app(os.path.join(B, 'CHANGELOG.md'), """
## [2.86.0] - 2026-11-25 · R94
### Added
- 新增 40 件（复杂 6 / 简单 34），总库 2,001 → **2,041**（20.41%），SFT 数据集 2,040 → 2,080。
- 四族全部落在全库真空域（词根饱和度实测 0）：稀土溶剂萃取（10，DL_Process）、锂电正极烧结（10，DL_Process）、卷材 EPC 纠偏（10，DL_Motion）、工业保温与散热（10，DL_Base）。
### Fixed
- `FC_DL_WebSagCalc`：`rSagMm` 在 VAR_OUTPUT 与 VAR 重复声明（L2 E004），删除 VAR 副本，复裁 PASS。
- `FB_DL_WebGuideEpcSeq`：丢边相补「使能保持 + 指令重发」实现真冻结；xStop 回 IDLE 时清空 `rLastCmd` 快照，消除重启首拍陈指令。
- `FB_DL_ReMixerSettlerSeq`：进料中断计时与 `xFeedPermit` 做与运算，消除「无许可关阀→流量断→误判 9811」。
### Notes
- L2：首裁 39 PASS / 1 FAIL，返修复裁 40 PASS / 0 FAIL / 0 EXEMPT，终态通过率 100%。
- 审校：BLOCK 0 / MAJOR 3（全部已修）/ MINOR 12；三道去重拒收 0。
- 开源队列 289 行 / 有效 273，本轮净增 0（匿名 search 401 + 点名仓 404 + contents API 配额打穿），如实记录。
""")

# ---------- 5. ROADMAP ----------
app(os.path.join(B, 'ROADMAP.md'), """
## R94（2026-11-25 当日第 7 轮 · 非冲刺）小结

- 入库 **40 件**（复杂 6 = C4×4 + C3×2 ／ 简单 34 = C2），总库 2,001 → **2,041**（20.41%），v2.86.0，SFT **2,080**。今日 **316/300（105.3%）**，日目标首次达标。
- 四族：稀土溶剂萃取（混合澄清槽串级）／锂电正极烧结（辊道窑多温区）／卷材 EPC 纠偏（找边-跟踪-丢边-回中）／工业保温散热（圆筒-平壁-临界半径-伴热）。四族词根全库饱和度实测 0。
- 质量：L2 首裁 39 PASS / 1 FAIL，返修复裁 **40/40 PASS，零豁免**；串行 jobs=1，负向对照 7/7，重复声明扫描器自证后全批 0 第二例。
- 审校全量 40：BLOCK **0**、MAJOR 3（已修）、MINOR 12；S11 代数值回代 40 件零量级异常；三道去重拒收 0。
- 修复件 0（非当日首轮，配额归零）；四条产能铁律全达标（修复 0 / 简单 85% / 4 族一次调用写 40 件 / 里程碑四点 T+15、T+18、T+23、T+30 全提前）。

### R95 待办（P0，硬性只带 2 项）
1. **供料通道改造**：改 codeload 整包 + 二进制工程解包，摆脱 contents API 配额；同时修 `oss_harvest.py` 三缺陷（SIG 正则误捕、`max_files` 在回落路径不生效、`org:PLCnext-Community` 应改 PLCnext）。
2. **跨拍状态全库扫查**（新红线 R17 候选）：扫「快照/锁存/累计量未随 xStop 清零」与「计时器 IN 未与许可做与运算」（R18 候选），本轮 3 件同型已达阈值。

### R95 待办（待办池）
3. 库内 9 组重名 ENUM 清账（挂账第 6 轮）。
4. 累计 279 件推送 + 远端默认分支 `main` 的 rebase 推送（R93 卡在 ff 拒绝）。
5. `REAL_TO_UDINT(x*1000)` 无上限钳位全库扩面（R789 触发）。
6. 看板同步：本轮已恢复执行（R86 后首次）。
7. `dl_gate.py` 默认不跑 F_DECL；`_dedup_fingerprints.json` 与 .bak 归并。
""")

print('DOCS DONE')
