# -*- coding: utf-8 -*-
import io, os, re, glob, json, collections

LIB = r'C:\Library'
EV = os.path.join(LIB, '_EXPERT_EVOLUTION')
STAGE = os.path.join(LIB, '_Staging_Raw', '2026-11-25')
CATS = ['DL_Base', 'DL_MathData', 'DL_Algo', 'DL_Device', 'DL_Motion', 'DL_Process']

add = json.load(io.open(os.path.join(STAGE, 'r92_added.json'), encoding='utf-8'))
TOTAL = len(json.load(io.open(os.path.join(LIB, 'INDEX_REGISTRY.json'), encoding='utf-8')))
tot_lines = 0
for c in CATS:
    for f in glob.glob(os.path.join(LIB, c, '*.st')):
        tot_lines += sum(1 for l in io.open(f, encoding='utf-8', errors='ignore') if l.strip())
print('TOTAL_LINES', tot_lines)

# ---- README 行数口径校正为实测 ----
p = os.path.join(LIB, 'README.md')
s = io.open(p, encoding='utf-8').read()
s = re.sub(r'全库约 3\d{2},\d{3} 行', '全库约 {:,} 行'.format(tot_lines), s, count=1)
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)

# ---- 触及子库 VERSION 增量 ----
per = collections.Counter(a['cat'] for a in add)
for c, n in per.items():
    vp = os.path.join(LIB, c, 'VERSION.md')
    if not os.path.exists(vp):
        continue
    vs = io.open(vp, encoding='utf-8').read()
    vs = vs.rstrip() + '\n\n## R92（2026-11-25）\n- 新增 ' + str(n) + ' 件；本轮合计 ' + str(TOTAL) + ' 件（全库）。\n'
    io.open(vp, 'w', encoding='utf-8', newline='\n').write(vs)

# ---- 五本进化账本（游标 R730 起，每席 ≤5 条）----
EVO = {
'DIRECTOR_EVOLUTION.md': [
 ('DIRECTOR', '产能', 'R92 单轮 40 件、墙钟 70′，编码 3′ 完成，收口 20′', '产能已非约束，收口是唯一瓶颈，别再调编码批大小', 'R730'),
 ('DIRECTOR', '质量', '3 条 BLOCK 全为系数错，12 项扫查「量纲一致性」项零命中', '该项形同虚设，须改为代数值回代验算才能生效', 'R731'),
 ('DIRECTOR', '流程', '公开检索接口在本轮未产出任何可用语料', '开源源只是 30% KPI 的象征，垂直工艺族应正式豁免', 'R732'),
],
'PLC_EXPERT_EVOLUTION.md': [
 ('PLC', '量纲', 'CIP 件浓度差已按 % 计，却又除 100，补碱量偏小 100 倍', '凡「百分比参与」的式子，先在纸面代一组数回代，再落码', 'R733'),
 ('PLC', '量纲', '酵母件把 hL 直接当 mL，需细胞数偏小 1000 倍', '体积换算写成独立中间变量（fVolumeMl），不内联乘系数', 'R734'),
 ('PLC', '基准', '过剩 AlF3 以 CR=2 为基准，纯冰晶石算得 −20%', '工艺基准值必须写进注释并给一个「已知点应得 0」的验算式', 'R735'),
 ('PLC', '安全', '拉丝 FB 四相缺 NOT xEnable，升速中撤使能无效', '每个 CASE 分支除故障优先外，第二判据必须是使能撤销', 'R736'),
 ('PLC', '安全', '换极 FB 的 NEWANODE/COVER 无超时，执行器长通', '任何「等外部反馈」的相都必须带 TON 超时，无一例外', 'R737'),
],
'COMPILE_VERIFIER_EVOLUTION.md': [
 ('COMPILE', '闸限', '40/40 PASS 与审校 3 条 BLOCK 并存，说明闸只证语法', '战报须并列「L2 通过率」与「工艺缺陷数」，禁单看前者', 'R738'),
 ('COMPILE', '码位', '缺 END_FUNCTION 实测 E007、缺 END_METHOD 实测 E006', '码位以实测为准，禁照抄历史记录', 'R739'),
 ('COMPILE', 'ENUM', '新增 4 枚举全库唯一，25 个成员名零碰撞', '大写状态名与库内驼峰命名天然隔离，命名风格即防线', 'R740'),
],
'OSS_HUNTER_EVOLUTION.md': [
 ('OSS', '方法论', 'PLCnext 345 仓 / TwinCAT 404 仓，远超 PLCopen 教材仓', '下轮起定向 PLCnext 与 TwinCAT 生态，不再泛搜', 'R741'),
 ('OSS', '检索', '逐词单测 8 词：7 个 0 命中，1 个为生物学科研码', '禁止 OR 组合检索式已第 2 轮验证有效', 'R742'),
 ('OSS', '合规', '零红区拉取；AGPL 仓已排除', '许可证正文复核不可省，API 判绿已误判 2 次', 'R743'),
],
'QA_DEDUP_EVOLUTION.md': [
 ('QA', '扫查', '第 4 项 R19 三阶首轮命中 2 件 FB 新形态', 'R19 需拆为三子项：闸断通路/回退源/二阶闸', 'R744'),
 ('QA', '扫查', '「量纲一致性」项本轮对 3 条 BLOCK 全部漏检', '该项须改为「代一组数回代，与手算值比对」才有拦截力', 'R745'),
 ('QA', '去重', '道 2 的 24 桶全为全 REAL 假阳性，桶内参数名重合 ≤0.17', '纯 REAL 同参数桶应整体排除，已第 3 轮实证', 'R746'),
],
}
for fn, rows in EVO.items():
    p = os.path.join(EV, fn)
    txt = '\n\n## R92（2026-11-25）\n'
    for seat, typ, phen, lesson, rid in rows:
        txt += '- [' + rid + '] ' + typ + ' | ' + phen + ' | ' + lesson + '\n'
    with io.open(p, 'a', encoding='utf-8', newline='\n') as f:
        f.write(txt)
print('EVO OK 18 条 R730-R746')

# ---- DAILY_RETRO 追加 ----
retro = """
## 2026-11-25 · 当日第 5 轮（R92）
### 数据回采（R88~R92，当日 5 轮）
| 轮次 | 入库 | 复杂/简单 | L2 通过 | 拒收 | 墙钟 |
|---|---|---|---|---|---|
| R88 | 39 | 4 / 35 | 40/40 | 1 | 59′ |
| R89 | 39 | 4 / 35 | 40/40 | 1 | 47′ |
| R90 | 40 | 4 / 36 | 40/40 | 0 | 25′ |
| R91 | 40 | 4 / 36 | 40/40 | 0 | 46′ |
| R92 | 40 | 4 / 36 | 40/40 | 0 | 70′ |
当日累计 **198/300（66.0%）**，总库 **1,962/10,000（19.62%）**。

### 瓶颈定位（量化）
1. **逻辑收口层 29%**（20′/70′）：BLOCK → 改码 → 返修复裁 → 回归，四跳。今日 5 轮共 6 条 BLOCK，全部为系数/量纲错，理论上可 100% 机检。
2. **编译闸 0.33 s/件已不是瓶颈**（13 s/40 件），说明 R85~R91 的闸提速工作收益已榨干。
3. 编码 3′/40 件，占比 4%，**产能侧已无优化空间**。

### 三项优化（下一轮生效）
1. **流程**：把「代数值回代」做成本地机检锚点 `dl_gate.py --numeric`，对每个含除法的 FC 自动代一组典型值并与人手给的期望值比对，命中即 FAIL —— 目标把 3 条 BLOCK 压到 0，收口 20′→8′。
2. **专家定义**：`plc-programming-expert` 派单模板新增两栏必填——「基准点验算」与「量纲换算中间变量」，微调幅度 <15% 原文。
3. **提示词**：新增红线 R24「凡百分比参与的式子，落码前须代一组数回代」。

### 产能达成分析（必答）
- 实际 198 / 300，缺口 **102**，达成率 66.0%。
- 归因：**不是**分轨/七成简单/族模板/里程碑哪条铁律没执行 —— 四条全达标，单轮 40 件已连续 7 轮稳定。缺口纯粹来自**当日只跑了 5 轮**。
- 结论（量化）：300/日 需 **≥7.5 轮/日**（40×7.5=300）。当前 3h/轮 → 24h 内理论 8 轮，但含跨零点与人工裁决等待，实际可达 6~7 轮 = 240~280 件。
- 二选一方案（第 13 次提请裁决）：**A 日目标降至 200（推荐，当前 5 轮即可达标 99%）** / B 保持 300 但触发间隔 3h→2h 且每轮墙钟 ≤40′。

### 架构效率评估
- 并行有效：猎人（网络 IO 18′）与编码（3′）、入库脚本（主控）真正重叠，未占主链。
- 应降级串行：无。但**返修复裁与入库存在顺序耦合**（本轮入库早于返修复裁结论 5′），属流程瑕疵，R93 改为「返修复裁出结论后再入库」。

### 资源策略（下一轮试验）
- 卸载到免费云端 CI：全库 L2 扫（1,962 件约 11′）、JSONL 结构校验、README 徽章与行数统计生成。

### ⬆ 已建议的指令变更清单
1. 日目标 300 → 200（或间隔改 2h）。
2. 溯源 30% 对垂直工艺族整体豁免（已连续 6 轮实测 0 命中）。
3. 安全侧缺陷（使能出口/超时/出口闸）不受「修复 4 件/轮」配额限制。
4. 审校「量纲一致性」项改为代值回代验算。
5. 返修复裁结论必须先于入库。
6. 子代理预算 5→6（+1 常设返修位），今日 5 次已满额无余量。
"""
with io.open(os.path.join(EV, 'DAILY_RETRO.md'), 'a', encoding='utf-8', newline='\n') as f:
    f.write(retro)
print('RETRO OK')
