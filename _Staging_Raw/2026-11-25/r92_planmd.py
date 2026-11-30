import json

T = json.load(open('_Staging_Raw/2026-11-25/r92_targets.json', encoding='utf-8'))
fam_name = {
 'A': 'AGV/AMR 移动底盘运动学（DL_Motion · 补最薄子库）',
 'B': '铝电解槽 potline 工艺（DL_Process）',
 'C': '玻璃纤维拉丝 bushing drawing（DL_Device）',
 'D': '啤酒酿造糖化发酵与 CIP（DL_Process）',
}
cx = [t for t in T if t['tier'] == '复杂']
sp = [t for t in T if t['tier'] == '简单']

L = []
L.append('# ROUND_PLAN_R92（2026-11-25 当日第 5 轮 · 冲刺轮）')
L.append('')
L.append('- 轮次开始：2026-11-25T12:55:30+08:00　｜　目标 40　｜　复杂上限 4（冲刺口径）｜　修复名额 0（非当日首轮）')
L.append('- 当日基数：共库 1,922 / 10,000（19.22%）· 今日 158/300（52.7%）· 冲刺判定 158 < 5×38=190 → 复杂上限降为 4')
L.append('- 距 300 差 142 件；按 39~40 件/轮需再 4 轮（R92~R95）方可收口')
L.append('')
L.append('## 一、盘点结论')
L.append('')
L.append('| 指标 | 数值 |')
L.append('|---|---|')
L.append('| 总库 | 1,922 / 10,000（19.22%） |')
L.append('| 今日累计 | 158 / 300（52.7%） |')
L.append('| 分类分布 | Base 223 / MathData 454 / Algo 194 / Device 329 / **Motion 171（最薄）** / Process 551 |')
L.append('| 复杂度分布 | C1 203 / C2 596 / C3 395 / C4 273 / C5 189 / C6 131 / C7 75 / C8 38 / C9 22 |')
L.append('| SFT JSONL | 1,961 行 |')
L.append('| 磁盘 .st | 1,922（与 registry 双向差集 0） |')
L.append('| 开源队列 | 236 行 / 绿 172 / 黄 64 / 红 0 |')
L.append('| 上轮 L2 | R91 40/40 PASS，零 FAIL，连续第 14 轮 |')
L.append('| 存量缺陷 | 跨文件 ENUM 同名旧账 **11 处**（挂账第 3 轮）；R5 英文注释 13 处；R19 二阶变体待扩面 |')
L.append('')
L.append('## 二、族组织（4 族 × 10 件，每族 9 简单 + 1 复杂）')
L.append('')
for f in ['A', 'B', 'C', 'D']:
    L.append('### 族 %s — %s' % (f, fam_name[f]))
    L.append('')
    L.append('| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |')
    L.append('|---|---|---|---|---|---|---|---|---|')
    for t in [x for x in T if x['fam'] == f]:
        batch = '1-复杂' if t['tier'] == '复杂' else '1-简单'
        L.append('| %d | %s | %s | %s | %s | clean-room 自研 | %s | %s | %s |' % (
            t['seq'], t['name'], t['cat'], t['prefix'], t['func'], t['cx'], batch, t['tier']))
    L.append('')

L.append('## 三、撞名与语义三查（名称 / 签名 / 语义邻件）')
L.append('')
L.append('- 名称精确查：对 registry 1,922 个在册名做 `lower()` 精确比对 → **驳回 1 名**：')
L.append('  - `FC_DL_WortExtractYieldCalc`（麦汁糖化收得率）与在册同名件精确撞名 → 驳回，替换为 `FC_DL_WortAerationRateCalc`（冷麦汁充氧量），语义不重叠。')
L.append('- 近似查：`difflib` cutoff 0.90 全库比对 → 终版 40 名**零命中**。')
L.append('- 语义邻件查：逐族核对近邻域，说明如下：')
L.append('  - 族 A：库内仅 `FB_DL_AgvDockingHandshake` 1 件涉 AGV，且为对接握手协议层；本族为**运动学解算层**（麦轮/差速/纯追踪/Stanley/阿克曼），无重叠。`mecanum`/`odometry`/`pursuit`/`stanley`/`ackermann` 关键词全库 0 命中。')
L.append('  - 族 B：库内仅 `FC_DL_AnodeCurrentDensityCalc` 1 件涉阳极电流密度（通用计算）；本族为**铝电解槽整槽工艺**（分子比/下料/效应/槽电压/电流效率），无重叠。`potline`/`alumin` 0 命中。')
L.append('  - 族 C：`fiberglass`/`bushing` 0 命中；`dryer` 6 件均为通用烘干设备，与漏板拉丝无关。')
L.append('  - 族 D：`brew`/`ferment`/`keg` 0 命中；`FC_DL_WortExtractYieldCalc` 已属在册件，本轮避开。')
L.append('- 磁盘差集前置：40 名对 6 个子库 `.st` 实际文件比对 → **零命中**，无重复写盘。')
L.append('')
L.append('## 四、派单要点（写进编码席指令的红线加严项）')
L.append('')
L.append('- R11：全部 VAR 声明分号结尾，行尾注释时分号在注释前。')
L.append('- R10：禁 `LREAL(x)` 式构造转换，一律 `REAL_TO_LREAL` / `INT_TO_UINT`。')
L.append('- R8/R9：METHOD 先声明后实现，每个 METHOD 必须 `END_METHOD`。')
L.append('- R19 三阶加严（R91 教训）：**非有限闸必须闸断实值通路**，且故障侧回退源不得引用被检入参；兜底后须二阶终闸；终闸比较用 `>=` / `<=` 防边界塌陷。')
L.append('- 冷启动专项（R90 教训）：所有锁存量须给安全初值，禁止上电 0.0 直穿执行器。')
L.append('- R7：TON / R_TRIG 实例无条件周期刷新，不得置于 IF 内。')
L.append('- 跨文件 ENUM：新增枚举名一律带族前缀且入册前比对全库 1,922 件，杜绝第 12 处同名异义。')
L.append('- 文件头：`(* 开源溯源：clean-room 自研 / 族名 / ST 生态实测 0 命中 *)`。')
L.append('')
L.append('## 五、里程碑')
L.append('')
L.append('| 检查点 | 计划 | 内容 |')
L.append('|---|---|---|')
L.append('| T+15′ | 13:10 | 本规划表落盘 + 编码席派单 |')
L.append('| T+40′ | 13:35 | 编码 ≥28 件交付（不足转简单件冲刺） |')
L.append('| T+50′ | 13:45 | 编译闸裁决 ≥28 件 |')
L.append('| T+60′ | 13:55 | 入库 + 战报 + 飞书 |')

open('_Staging_Raw/2026-11-25/ROUND_PLAN_R92.md', 'w', encoding='utf-8').write('\n'.join(L))
print('written', len(L), 'lines')
