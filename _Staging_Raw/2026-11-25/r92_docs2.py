# -*- coding: utf-8 -*-
import json, io, os, glob, datetime, collections

LIB = r'C:\Library'
STAGE = os.path.join(LIB, '_Staging_Raw', '2026-11-25')
ADD = json.load(io.open(os.path.join(STAGE, 'r92_added.json'), encoding='utf-8'))
reg = json.load(io.open(os.path.join(LIB, 'INDEX_REGISTRY.json'), encoding='utf-8'))
items = reg if isinstance(reg, list) else reg.get('components', [])
TOTAL = len(items)
cats = collections.Counter(x['category'] for x in items)
jp = os.path.join(LIB, '_AI_Training_Dataset', 'daoli_st_sft_dataset.jsonl')
JSONL = sum(1 for _ in io.open(jp, encoding='utf-8'))
TODAY = 158 + len(ADD)
cx = collections.Counter(a['cx'] for a in ADD)
tier = collections.Counter(a['tier'] for a in ADD)
LINES = sum(a['lines'] for a in ADD)
FAMS = collections.Counter(a['fam'] for a in ADD)
FAMN = {'A': 'AGV/AMR 移动底盘运动学', 'B': '铝电解槽 potline 工艺', 'C': '玻璃纤维拉丝', 'D': '啤酒酿造糖化发酵与 CIP'}
DISK = sum(len(glob.glob(os.path.join(LIB, c, '*.st'))) for c in
           ['DL_Base', 'DL_MathData', 'DL_Algo', 'DL_Device', 'DL_Motion', 'DL_Process'])

def app(p, text):
    with io.open(p, 'a', encoding='utf-8', newline='\n') as f:
        f.write(text)

def rd(p):
    return io.open(p, encoding='utf-8').read()

n = len(ADD); nc = tier['复杂']; ns = tier['简单']
sp = 100.0 * ns / n
todayp = 100.0 * TODAY / 300
totalp = TOTAL / 100.0

# ---------- CHANGELOG ----------
cl = "\n## [v2.83.0] - 2026-11-25 (R92)\n### Added\n"
cl += "- 新增 " + str(n) + " 个组件（复杂 " + str(nc) + " / 简单 " + str(ns) + "），共 " + str(LINES) + " 行，四个新工艺域：\n"
cl += "  - 族 A「AGV/AMR 移动底盘运动学」" + str(FAMS['A']) + " 件（DL_Motion，补最薄子库 171→181）：麦轮正逆解、差速里程计、纯追踪、Stanley、阿克曼、滑移率、曲率限速、充电桩对准 + 路径跟踪状态机\n"
cl += "  - 族 B「铝电解槽 potline」" + str(FAMS['B']) + " 件（DL_Process）：分子比、氧化铝下料、效应能耗、槽电压分解、电流效率、槽温过热度、铝水平、母线分流、打壳能耗 + 换极十相顺控\n"
cl += "  - 族 C「玻璃纤维拉丝」" + str(FAMS['C']) + " 件（DL_Device）：漏板分区温度、孔口流量、纤维直径、排线节距、上胶率、丝束张力、功率平衡、冷却风量、丝饼含水 + 拉丝启动八相顺控\n"
cl += "  - 族 D「啤酒酿造」" + str(FAMS['D']) + " 件（DL_Process）：糖化热量、麦汁充氧、煮沸蒸发、发酵度、酵母接种、双乙酰还原、桶装背压、CIP 碱浓、冷负荷 + 发酵温度阶梯顺控\n"
cl += """### Fixed
- `FC_DL_CipCausticStrengthCalc`：碱量缺额多除 100，补碱量偏小 100 倍（CIP 永久欠配）→ 按 x=(C_t−C_n)V/(C_s−C_t) 重算
- `FC_DL_YeastPitchRateCalc`：体积按 L 当 mL，需细胞数与酵母泥质量偏小 1000 倍 → 增 fVolumeMl 换算
- `FC_DL_PotlineBathRatioCalc`：过剩 AlF3 基准误用 CR=2，纯冰晶石输出 −20% → 改除 3（Na3AlF6 = 3NaF·AlF3）
- `FB_DL_BushingDrawStartSeq`：DRIP/ATTACH/RAMP/BREAK 四相补「使能撤销 → IDLE」安全出口
- `FB_DL_AgvPathTrackSeq`：距离比例速度加非负钳位，消除 fDist≤0 的倒车指令
- `FC_DL_WortAerationRateCalc`：缺省空气流量 20→1.2 Nm³/h，缺省组态落回 8~10 mg/L 工艺窗
- `FB_DL_PotlineAnodeChangeSeq`：NEWANODE/COVER 两相补超时（90 s / 120 s），防铺料执行器长通
### Changed
- DL_Motion 子库 171→181 件；四族全部 clean-room，ST 生态逐词实测 0 命中
"""
app(os.path.join(LIB, 'CHANGELOG.md'), cl)

# ---------- ROADMAP ----------
app(os.path.join(LIB, 'ROADMAP.md'),
    "\n### R92（2026-11-25 当日第 5 轮）小结\n"
    "- 入库 " + str(n) + " 件（复杂 " + str(nc) + " / 简单 " + str(ns) + "），本轮零拒收；累计 " + str(TOTAL) + " / 10,000。\n"
    "- 四族：AGV/AMR 运动学（DL_Motion 补薄）、铝电解 potline、玻纤拉丝、啤酒酿造。\n"
    "- L2：闸席原生 40/40 PASS，连续第 15 轮零 FAIL 零豁免；负向对照 5/5 命中。\n"
    "- ★ 审校 3 条 BLOCK 全为量纲/系数错（100× / 1000× / 基准 CR=2 应为 3），L2 语法闸无法发现。\n"
    "- R93 待办：① 3 条 MAJOR 未修（BushingPowerBalance 缺省组态、BathTempDeviation 灵敏度 /8、WinderTraversePitch 输出语义 31×）② 旧账 11 处跨文件 ENUM ③ 累计 159 件待推 CI ④ 「代数值回代」机检锚点 ⑤ 队列补 ≥260 ⑥ DL_Base 223 件偏薄，补 1 族×10\n")

# ---------- EVOLOG ----------
app(os.path.join(LIB, 'AGENT_EVOLUTION_LOG.md'),
    "\n## R92（2026-11-25）— 五席原生 1/5，原名回退 4/5\n"
    "- 编码席单次调用写盘 40 件（4 族 ×10），未分批，墙钟 3′。\n"
    "- 编译闸「跨文件 ENUM 符号表」维度继续生效：4 个新枚举全库唯一，零新增冲突；旧账 11 处仍在。\n"
    "- 审校 12 项扫查第 4 项（R19 三阶）首轮命中 2 件 FB 新形态：「相内缺使能出口」「相无超时」。\n"
    "- 主控复核 3/3 BLOCK 全成立（误判率 0%），连续第 4 轮 0%。\n"
    "- 新教训：量纲错是当前最大盲区——3 条 BLOCK 全是「公式对、系数错」，12 项扫查的「量纲一致性」项均未拦住，需改为代数值回代验算。\n")

# ---------- 战报 ----------
B = []
B.append('# BATTLE_REPORT_R92（2026-11-25 当日第 5 轮 · 冲刺轮）')
B.append('')
B.append('> 轮次窗口 12:55→' + datetime.datetime.now().strftime('%H:%M') + '　｜　模式 SPRINT（复杂上限 4）　｜　修复名额 0（非当日首轮）')
B.append('')
B.append('## 1. 产能')
B.append('')
B.append('| 项 | 值 |')
B.append('|---|---|')
B.append('| 计划 | 40（复杂 4 + 简单 36） |')
B.append('| **入库** | **' + str(n) + '**（复杂 ' + str(nc) + ' / 简单 ' + str(ns) + '） |')
B.append('| 拒收 | 0 |')
B.append('| 简单件占比 | ' + ('%.1f' % sp) + '%（铁律 ≥70%） |')
B.append('| 总行数 | ' + str(LINES) + '（均值 ' + ('%.0f' % (LINES / n)) + ' 行/件） |')
B.append('| 今日累计 | **' + str(TODAY) + ' / 300（' + ('%.1f' % todayp) + '%）** |')
B.append('| 总库 | **' + str(TOTAL) + ' / 10,000（' + ('%.2f' % totalp) + '%）** |')
B.append('| SFT JSONL | ' + str(JSONL) + ' 行 |')
B.append('| 修复件 | 0（不计产出；本轮 7 处修为新件自身缺陷） |')
B.append('')
B.append('## 2. 分档与族分布')
B.append('')
B.append('| 族 | 域 | 件数 |')
B.append('|---|---|---|')
for k in ['A', 'B', 'C', 'D']:
    B.append('| ' + k + ' | ' + FAMN[k] + ' | ' + str(FAMS[k]) + ' |')
B.append('')
B.append('复杂度：' + ' / '.join(k + ' ' + str(v) for k, v in sorted(cx.items())) +
         '；分类：' + ' / '.join(k.replace('DL_', '') + ' ' + str(v) for k, v in sorted(cats.items())))
B.append('')
B.append('## 3. 编译闸（闸席原生裁决，主控未代判）')
B.append('')
B.append('- **40/40 PASS，零 FAIL，零 EXEMPT（连续第 15 轮）**；串行 jobs=1，13 s / 0.33 s 件。')
B.append('- 负向对照 **5/5 命中**（缺 END_FUNCTION→E007、未声明→E048、IF 无 END_IF→E006+E007、真实件投毒→E048、缺 END_VAR→E007）。')
B.append('- 跨文件 ENUM：新增 4 枚举（AgvTrackState / AnodeChangePhase / DrawStartPhase / FermentRampPhase）**全库唯一**，25 个成员名零碰撞；旧账 11 处仍在。')
B.append('- 返修复裁（第 2 次召唤）7 件：见 GATE_R92.md 追加节。')
B.append('')
B.append('## 4. 审校去重（全量 40 件）')
B.append('')
B.append('- 裁决：PASS 15 / **BLOCK 3** / MAJOR 10 / MINOR 12；主控复核 **3/3 成立，误判率 0%**（连续第 4 轮 0%）。')
B.append('- 3 条 BLOCK **全部是量纲/系数错**：CIP 补碱 1/100、酵母接种 1/1000、过剩 AlF3 基准 CR=2 应为 3。**已全部修复并回归 PASS**。')
B.append('- 另修 4 处 MAJOR（安全相关）：拉丝四相使能出口、AGV 负速度、充氧缺省组态、换极两相超时。')
B.append('- 三道去重：道1 0（最高相似 0.757）/ 道2 24 桶全为全 REAL 假阳性（桶内参数名重合 ≤0.17，按 R722 排除）/ 道3 拒收 0，有效变体 38，存疑放行 2。')
B.append('')
B.append('## 5. 开源供料')
B.append('')
B.append('- 队列 236 → **251 行 / 有效 251（绿 191 / 黄 60 / 红 0）**，净 **+15 全绿**。')
B.append('- ★ 方法论进展：PLCnext / TwinCAT 生态库存远超 PLCopen 教材仓（PLCnext 345 仓 / TwinCAT 404 仓），下轮起定向。')
B.append('- 4 族逐词命中：`pursuit` 0 / `mecanum` 0 / `odometry` 0 / `potline` 0 / `bushing` 0 / `fermentation` 1（通用生物学科研码，拒并入）/ `brewery` 0 / `fiberglass` 0。**溯源占比 0/40 = 0%（如实，未虚报）**。')
B.append('- 合规：零红区拉取；AGPL 仓（Ocean / octave / m_files）已排除。')
B.append('')
B.append('## 6. 三方对账')
B.append('')
B.append('| 口径 | 数值 | 差 |')
B.append('|---|---|---|')
B.append('| registry 条数 | ' + str(TOTAL) + ' | — |')
B.append('| 磁盘 .st 文件数 | ' + str(DISK) + ' | ' + str(DISK - TOTAL) + ' |')
B.append('| JSONL 行数 | ' + str(JSONL) + ' | +' + str(JSONL - TOTAL) + '（R70 前遗留，历轮恒定） |')
B.append('')
B.append('## 7. 逐席召唤模式（如实）')
B.append('')
B.append('| 席位 | 实际 ID | 模式 |')
B.append('|---|---|---|')
B.append('| 主控 | 本会话 | 原生 |')
B.append('| 开源供料 | `dlf-oss-hunter` 报 not available → **`daoli-oss-hunter`** | 原名回退 |')
B.append('| 编码 | **`plc-programming-expert`** | 原名回退 |')
B.append('| 编译闸 | **`daoli-compile-verifier`** ×2（首裁 + 返修复裁） | 原名回退 |')
B.append('| 审校去重 | **`daoli-qa-dedup`** | 原名回退 |')
B.append('')
B.append('团队包 `daoli-lib-factory` **连续第 10 轮未生效**（`enabledPlugins=true` 但 agent 未注册）→ **须重启 WorkBuddy**。零 general-purpose 兜底（第 69 轮）。子代理 5 个（满额）。WebSearch 0/3。')
B.append('')
B.append('## 8. 里程碑（T = 12:55:30）')
B.append('')
B.append('| 检查点 | 要求 | 实际 | 判定 |')
B.append('|---|---|---|---|')
B.append('| 规划表落盘 | T+15′ | T+5′ | 提前 |')
B.append('| 编码 ≥28 件 | T+40′ | T+14′（40 件） | 提前 |')
B.append('| 闸裁 ≥28 件 | T+50′ | T+22′（40 件） | 提前 |')
B.append('| 入库与战报 | T+60′ | T+70′ | **超时 10′**（返修复裁 + 7 件改码占用） |')
B.append('')
B.append('## 9. 演进')
B.append('')
B.append('- 五席各追加 ≤5 条，游标 R730 起共 18 条（见 `_EXPERT_EVOLUTION/`）。')
B.append('- 关键新规：R730（量纲错须代数值回代）、R731（每相必须有使能出口）、R732（每相必须独立超时）。')
B.append('')
B.append('## 10. 瓶颈（量化）')
B.append('')
B.append('- 第一瓶颈：**逻辑收口层 29%**（20′/70′）—— BLOCK→改码→返修复裁→再回归 4 跳；3 条 BLOCK 全是系数错，本属可机检范畴。')
B.append('- 第二瓶颈：**开源采集 18′**（猎人独立跑，与编码并行故不占主链，但结果晚于闸裁）。')
B.append('- 产能结论：单轮 40 件已连续 7 轮稳定，四条铁律全达标；**300/日 需 ≥8 轮/日**，当前 5 轮 ' + str(TODAY) + ' 件。')
B.append('')
B.append('## 11. 下轮 R93 P0')
B.append('')
B.append('1. 3 条未修 MAJOR：BushingPowerBalance 缺省组态、BathTempDeviation 灵敏度 /8、WinderTraversePitch 输出语义 31×')
B.append('2. 旧账 11 处跨文件 ENUM 清账（一号债，挂账第 4 轮）')
B.append('3. 累计 **159 件待推 CI** + 改 `workflow_dispatch`（Git Data API 更新 ref 不触发 push 事件）')
B.append('4. 新增「代数值回代」机检锚点（专治系数错）+ R19 扩面')
B.append('5. 队列补 ≥260；按 PLCnext / TwinCAT 定向采集')
B.append('6. DL_Base 223 件偏薄，补 1 族×10')
B.append('7. 看板同步 `PUD2s8AwgtOg8otTa4Dyvl`（当日末轮）')
B.append('')
B.append('## 12. 风险')
B.append('')
B.append('- 今日 ' + str(TODAY) + '/300，剩 ' + str(300 - TODAY) + ' 件需 3 轮；若跨零点，当日口径会再分叉（R87 前例）。')
B.append('- 量纲错系统性存在：三天累计 8 条系数/基准类 BLOCK，编码席「公式转代码」环节缺自检。')

io.open(os.path.join(STAGE, 'BATTLE_REPORT_R92.md'), 'w', encoding='utf-8', newline='\n').write('\n'.join(B))

# ---------- 飞书 ----------
F = ("**道莅工业代码库 · R92 战报**（2026-11-25 当日第 5 轮）\n\n"
     "**看板**：总库 **" + str(TOTAL) + "/10,000（" + ('%.2f' % totalp) + "%）**　｜　今日 **" + str(TODAY) + "/300（" + ('%.1f' % todayp) + "%）**\n"
     "**本轮产出**：入库 **" + str(n) + "** 件（复杂 " + str(nc) + " / 简单 " + str(ns) + "，简单占比 " + ('%.1f' % sp) + "%），拒收 0，共 " + str(LINES) + " 行\n"
     "**四族**：AGV/AMR 移动底盘运动学 " + str(FAMS['A']) + " ｜ 铝电解 potline " + str(FAMS['B']) + " ｜ 玻纤拉丝 " + str(FAMS['C']) + " ｜ 啤酒酿造 " + str(FAMS['D']) + "\n"
     "**L2 编译闸**：40/40 PASS，零 FAIL 零豁免（连续第 15 轮），负向对照 5/5 命中\n"
     "**审校**：全量 " + str(n) + " 件，BLOCK 3 / MAJOR 10 / MINOR 12，主控复核 3/3 成立\n"
     "**★ 本轮教训**：3 条 BLOCK 全是量纲/系数错（补碱 1/100、酵母接种 1/1000、过剩 AlF3 基准 CR=2 应为 3），语法闸看不见 → 下轮加「代数值回代」机检\n"
     "**开源队列**：251 行（绿 191/黄 60/红 0），净 +15 全绿；溯源 0/40（4 族逐词实测 0 命中，如实）\n"
     "**JSONL**：" + str(JSONL) + " 行\n"
     "**第一瓶颈**：逻辑收口层 29%（改码→返修复裁→回归 4 跳）\n"
     "**下轮优化**：① 3 条未修 MAJOR ② 旧账 11 处 ENUM ③ 159 件待推 CI ④ 系数回代机检\n"
     "**风险**：今日 " + str(TODAY) + "/300，剩 " + str(300 - TODAY) + " 件需 3 轮；量纲错已成系统性盲区（三天 8 条）\n"
     "**召唤**：团队包连续第 10 轮未生效，四席走原名回退 → 需重启 WorkBuddy\n")
io.open(os.path.join(STAGE, 'Feishu_R92.md'), 'w', encoding='utf-8', newline='\n').write(F)

print('DOCS OK total=' + str(TOTAL) + ' today=' + str(TODAY) + ' added=' + str(n) + ' jsonl=' + str(JSONL) + ' disk=' + str(DISK))
