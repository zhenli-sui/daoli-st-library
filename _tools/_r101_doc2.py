# -*- coding: utf-8 -*-
import io, os, re, datetime

R = r'C:\Library'

# ---------- README ----------
p = os.path.join(R, 'README.md')
s = io.open(p, encoding='utf-8').read()
s = s.replace('Total%20Components-2205%20%2F%2010%2C000-blue',
              'Total%20Components-2245%20%2F%2010%2C000-blue')
s = s.replace('**Total Components: 2,205 / 10,000 (22.05%)**',
              '**Total Components: 2,245 / 10,000 (22.45%)**')
s = s.replace('**Version: v2.90.0**', '**Version: v2.91.0**')
s = s.replace('**SFT \u8bed\u6599: 2244 \u6761**', '**SFT \u8bed\u6599: 2284 \u6761**')
s = s.replace('**\u5168\u5e93\u7ea6 347,714 \u884c', '**\u5168\u5e93\u7ea6 355,527 \u884c')
io.open(p, 'w', encoding='utf-8').write(s)

# ---------- CHANGELOG ----------
cp = os.path.join(R, 'CHANGELOG.md')
c = io.open(cp, encoding='utf-8').read()
entry = """## v2.91.0 — R101 棉纺/淀粉糖/线缆/MDF 四族（2026-12-01）

- **产出 40 件**（复杂 C3~C4 8 / 简单 C1~C2 32），四族各 10 件：棉纺织环锭纺纱与织造、淀粉糖湿法淀粉与糖化精制、电线电缆绞线/绕包/铠装/护套、MDF 中密度纤维板线。总库 2,205 → **2,245**（22.45%），SFT 2,244 → **2,284**。
- **质量**：L1 40/40、L2 40/40（串行 `--no-cache`），拒收 0 / 豁免 0 / 未验证 0；三道去重 0 命中；数值回代 8 件 0 偏差。主控独立全量复核 40/40 PASS（实测 3.2 s/件，纠正 S4 的 13 s 计时误报）。
- **修缺陷 2 件**：`FB_DL_MdfMatformerMatHeightCtrl` 出口首拍误锁（BLOCK）→ 加单拍"本拍已计算"豁免；`FC_DL_MdfHotpressCureFactorCalc` 域闸与注释自相矛盾 → 域界 60→120℃ 并算术反证原域无达标算例。
- **S1 驳回 8/9 候选真空域**（词根饱和度），整族换域为棉纺织 → 真空域枯竭信号，下轮需补域池。
- 全轮 36 分钟，未破 48′ 硬切；七席全原生零兜底；S2 未触发（队列可用 272）。

"""
c = entry + c if 'v2.91.0' not in c else c
io.open(cp, 'w', encoding='utf-8').write(c)

# ---------- ROADMAP ----------
rp = os.path.join(R, 'ROADMAP.md')
m = io.open(rp, encoding='utf-8').read()
sec = """
## R101 小结（2026-12-01 04:00~04:36）

已入库 40 件（棉纺织 10 / 淀粉糖 10 / 电线电缆 10 / MDF 10），总库 2,245。全轮 36′，七席原生。

### R102 待办
1. 新开 4 族，先补候选域池并过饱和度扫描（生物发酵 / 造纸涂布 / 玻璃深加工 / 稀土分离）。
2. 修 `#35` O2 一拍残值（`bEnable` 撤销当拍未清 `_fOut`）；清 2 件挂账。
3. L3 数值闸：`dl_gate.py --numeric` 连续 5 轮不存在 → 立项或删除条款。
4. 任务存活看门狗：连续 4 轮靠事后发现，需外部定时查 status。
5. 云端看板同步（仅当日末轮）。
"""
if 'R101 小结' not in m:
    m = m.rstrip() + '\n' + sec
io.open(rp, 'w', encoding='utf-8').write(m)

# ---------- 进化账本 ----------
def app(fn, lines):
    fp = os.path.join(R, '_EXPERT_EVOLUTION', fn)
    if not os.path.exists(fp):
        return
    with io.open(fp, 'a', encoding='utf-8') as f:
        f.write('\n' + '\n'.join(lines) + '\n')

app('DIRECTOR_EVOLUTION.md', [
 '- [R101] 规划 | S1 驳回 8/9 候选真空域（水泥窑/铝挤压/锂电涂布/半导体清洗/烟草/制浆/印刷 + 自选玻璃），整族换棉纺织 | 真空域以每轮 4 个速度枯竭，2,245 件后选域已成第一瓶颈；下轮必须预置候选域池，不能指望临时找 | R800',
 '- [R101] 质量 | S4 报"40 件 L2 合计 13.0s"，主控实测 3.2s/件（全量复核 132s） | 子代理自报的耗时/规模数字一律不可信，S0 必须对关键量做一次独立复现再入库；本次靠复核才发现口径错误，裁决结论本身成立 | R801',
 '- [R101] 入库 | `_r101_reg.py` 首跑崩于 `complexity` 是 int 不是 str（`t["complexity"].lower()`） | S1 产出的 targets JSON 字段类型无 schema 约束，S0 入库脚本必须做类型兼容（int→C1..C4），不要假设字符串 | R802',
])
app('PLC_EXPERT_EVOLUTION.md', [
 '- [R101] 出口闸 | #35 `eIdle` 清 `_fOut:=0.0` 与尾闸下限 `_fOut<fBeltMin` 共存 → 首拍误锁、实例永久不可用 | "清零"与"下限判据"不可同时作用在同一量上；正确解是加"本拍是否已计算"单拍标志，而不是改判据或改清零值（两者都会引入新缺陷：跨量纲比较 / 停带带速非零） | R782',
 '- [R101] 域闸 | #33 `MHC_DT_MAX=60` 与头注 180/100℃ 矛盾，`bCureOk` 恒 FALSE | 域闸上限必须能容纳注释给的典型算例，否则该件永远不可用；发现矛盾时先算"域内是否存在达标算例"再决定改注释还是改域界 | R783',
])
app('COMPILE_VERIFIER_EVOLUTION.md', [
 '- [R101] 计时 | 40 件 L2 实测 3.2s/件，与"13.0s 合计"差 10× | 任何"合计 N 秒"的结论都要给单件分布；单件 <1s 一律先怀疑工具链空转（R100 已立此条，本轮再次触发） | R787',
 '- [R101] L3 | `dl_gate.py --numeric` 连续 5 轮不存在，19 件含除法件全靠人工回代 | 条款写了工具却不存在 = 每轮静默降级；必须二选一：落地开关，或从席位规范删除 | R788',
])
app('QA_DEDUP_EVOLUTION.md', [
 '- [R101] 机检误报 | `r19_gate` 对 BOOL 保持量（`_bFault`/`_bCfgBad`/`_bFin`）报 `R21_NO_SAFE_INIT`，40/40 全中 | BOOL 默认 FALSE 即安全侧，机检按 0.0 处理是假阳性源；建议拆 `R21_BOOL_SAFE_DEFAULT`（豁免）/`R21_ANALYTIC_NO_INIT`（告警） | R796',
 '- [R101] 去重 | 轮内 3 组同签名（同"C1 标量换算器"壳）判有效变体，未拒收 | 同壳不同物理域/量纲不构成语义重复；指纹去重必须叠加量纲维度，否则会把族模板派生误杀 | R797',
])
print('DOCS OK')
