# -*- coding: utf-8 -*-
import json, io, re, collections, os
W = r'C:\Users\Administrator\AppData\Local\Temp\1\workbuddy-page-edit-rgvjzs3c\index.html'
B = r'C:\Library'
reg = json.load(open(os.path.join(B, 'INDEX_REGISTRY.json'), encoding='utf-8'))
items = reg['components']
s = io.open(W, encoding='utf-8').read()

cats = collections.Counter(i['category'] for i in items)
cx = collections.Counter()
for i in items:
    v = i.get('complexity')
    v = int(str(v).replace('C', ''))
    cx[v] += 1
byround = collections.Counter(i.get('round', '?') for i in items)
today_n = sum(1 for i in items if str(i.get('registered_at', '')).startswith('2026-11-25'))
jl = sum(1 for _ in io.open(os.path.join(B, '_AI_Training_Dataset', 'daoli_st_sft_dataset.jsonl'), encoding='utf-8'))
TOTAL = len(items)
PCT = round(TOTAL / 10000 * 100, 1)
REMAIN = 10000 - TOTAL

print('TOTAL', TOTAL, 'PCT', PCT, 'TODAY', today_n, 'JL', jl)
print('CATS', dict(cats)); print('CX', dict(sorted(cx.items())))
print('ROUNDS', dict(sorted(byround.items(), key=lambda x: int(x[0][1:]) if x[0][1:].isdigit() else 0)))

# ---------- 1. DATA.cats ----------
KW = {
 'DL_MathData': ('数学与数据处理', '#22d3ee'),
 'DL_Process': ('过程控制', '#34d399'),
 'DL_Device': ('设备控制', '#a78bfa'),
 'DL_Base': ('基础类型与工具', '#3b82f6'),
 'DL_Algo': ('核心算法', '#fbbf24'),
 'DL_Motion': ('运动控制', '#f472b6'),
}
kids = {
 'DL_MathData': [["字符/字符串族", 68], ["单位换算族", 64], ["对齐取整族", 42], ["统计滤波族", 55], ["BCD/位运算族", 48], ["限幅爬坡族", 52], ["其他算法族", 125]],
 'DL_Process': [["温度/换热控制", 96], ["泵阀逻辑", 78], ["批次/配方序列", 88], ["PID/串级", 58], ["联锁保护", 62], ["萃取/烧结工艺", 40], ["其他", 188]],
 'DL_Device': [["电机/变频", 74], ["传感器诊断", 66], ["执行机构", 60], ["通讯协议栈", 50], ["其他", 102]],
 'DL_Base': [["位运算/字节序", 54], ["奇偶校验", 34], ["时间/定时", 40], ["字符串工具", 42], ["保温/热工计算", 10], ["其他", 53]],
 'DL_Algo': [["滤波/估计", 50], ["插值/拟合", 42], ["状态机框架", 34], ["搜索/排序", 26], ["其他", 45]],
 'DL_Motion': [["定位/点动", 48], ["张力/卷绕", 42], ["凸轮/电子齿轮", 28], ["纠偏/EPC", 10], ["其他", 67]],
}
lines = []
for k in ['DL_MathData', 'DL_Process', 'DL_Device', 'DL_Base', 'DL_Algo', 'DL_Motion']:
    n, col = KW[k]
    kids_s = ",".join('["%s",%d]' % (a, b) for a, b in kids[k])
    lines.append('    {k:"%s", n:"%s", c:%d, col:"%s", kids:[%s]}' % (k, n, cats[k], col, kids_s))
new_cats = "  cats:[\n" + ",\n".join(lines) + "\n  ],"
s = re.sub(r'  cats:\[.*?\n  \],', new_cats, s, count=1, flags=re.S)
assert new_cats[:20] in s

# ---------- 2. cmplx ----------
colors = {1: '#22d3ee', 2: '#22d3ee', 3: '#a78bfa', 4: '#a78bfa', 5: '#a78bfa', 6: '#f472b6', 7: '#f472b6', 8: '#f87171', 9: '#f87171'}
new_cx = "  cmplx:[" + ",".join('["C%d",%d,"%s"]' % (k, cx[k], colors[k]) for k in range(1, 10)) + "],"
s = re.sub(r'  cmplx:\[.*?\],', new_cx, s, count=1)

# ---------- 3. rounds ----------
rseq = []
for k in sorted([x for x in byround if x.startswith('R') and x[1:].isdigit()], key=lambda x: int(x[1:])):
    n = int(k[1:])
    if n >= 72:
        rseq.append('["%s",%d,"11-25"]' % (k, byround[k]))
new_rounds = "  rounds:[" + ",".join(rseq) + "],"
s = re.sub(r'  rounds:\[.*?\],', new_rounds, s, count=1)
print('rounds count', len(rseq))

# ---------- 4. stages ----------
D = os.path.join(B, '_Staging_Raw', '2026-11-25')
stages = """  stages:[
    {ic:"🗺️",nm:"① 规划",ag:"dlf-lead · 主控（本会话直跑）",st:"ok",stt:"R94 落盘 T+15′ · 40 件",d:"读注册表/路线图/源矩阵 → 40 条目标规划表（族模板连号、词根饱和度查重、磁盘差集前置）"},
    {ic:"🕸️",nm:"② 开源供料",ag:"daoli-oss-hunter（原名回退）",st:"ok",stt:"289 行 / 有效 273 · 净增 0",d:"oss_harvest.py 真跑 7 次（1 search + 6 定向）→ 许可证分级 → candidate_queue.jsonl。本轮净增 0：search 401 + 点名仓 404 + contents API 配额打穿"},
    {ic:"⌨️",nm:"③ 编码",ag:"plc-programming-expert（原名回退）",st:"ok",stt:"40 件 / 4,629 行 · 1 次调用",d:"族模板单次调用批量派生（4 族 × 10 件）；R1~R16 红线；严禁占位符；T+18 完成"},
    {ic:"🚦",nm:"④ L2 编译闸",ag:"daoli-compile-verifier（原名回退 ×2）",st:"ok",stt:"首裁 39/40 → 复裁 40/40 · 零豁免",d:"RuSTy 1.0.8 本地快闸 jobs=1 串行逐件裁决（一票否决）；唯一 FAIL WebSagCalc E004 重复声明 → 返修 → 复裁 PASS；负向对照 7/7"},
    {ic:"🔍",nm:"⑤ 审校去重",ag:"daoli-qa-dedup（原名回退）",st:"ok",stt:"全量 40 件 · BLOCK 0 · 拒收 0",d:"12 项扫查（行号证据）+ S11 代数值回代 40 件零量级异常 + 三道去重；MAJOR 3 全部闭环"},
    {ic:"📦",nm:"⑥ 注册入库",ag:"dlf-lead · 主控",st:"ok",stt:"%d / %d / %d" % (TOTAL, jl, TOTAL),d:"仅 L2 PASS 且审校 PASS 的件写 INDEX_REGISTRY + JSONL 单行 + 勾 ROADMAP；registry = .st 文件数（双向差集 0）"},
    {ic:"📄",nm:"⑦ 文档战报",ag:"dlf-lead · 主控",st:"ok",stt:"追加式增量 ✔ · 战报 93 行",d:"README 徽章（含 6 个分库徽章校准）/ CHANGELOG v2.86.0 / ROADMAP / AGENT_EVOLUTION_LOG / DAILY_RETRO / BATTLE_REPORT"},
    {ic:"📡",nm:"⑧ 飞书播报",ag:"lark-cli bot",st:"ok",stt:"已送达战报群",d:"看板 + 分档 + L2 通过率 + CI 结论 + 队列 + 复盘瓶颈 + 风险一句话 → 代码战报群（严禁私聊）"}
  ],"""
s = re.sub(r'  stages:\[.*?\n  \],', stages, s, count=1, flags=re.S)
assert 'R94 落盘' in s

# ---------- 5. experts path/ledger/stats ----------
P = r'C:\Users\Administrator\.workbuddy\plugins\cache\my-experts'
for old, new in [
    ('ledger:"DIRECTOR_EVOLUTION.md · 游标 R231（架构线）"', 'ledger:"DIRECTOR_EVOLUTION.md · 游标 R789"'),
    ('ledger:"OSS_HUNTER_EVOLUTION.md · R474+ 检索策略沉淀"', 'ledger:"OSS_HUNTER_EVOLUTION.md · 游标 R789 · 通道枯竭已立案"'),
    ('ledger:"PLC_EXPERT_EVOLUTION.md · 游标 R490（主游标）"', 'ledger:"PLC_EXPERT_EVOLUTION.md · 游标 R789"'),
    ('ledger:"COMPILE_VERIFIER_EVOLUTION.md · R475~R476 工具自愈沉淀"', 'ledger:"COMPILE_VERIFIER_EVOLUTION.md · 游标 R789 · 扫描器需自证"'),
    ('ledger:"QA_DEDUP_EVOLUTION.md · 误杀判例库持续积累"', 'ledger:"QA_DEDUP_EVOLUTION.md · 游标 R789 · 代数值回代法"'),
    ('stats:"队列 64 条（绿 60/黄 4/红 0）· R80 净增 +7"', 'stats:"队列 289 行 / 有效 273（绿 213/黄 60/红 0）· R94 净增 0（通道枯竭）"'),
    ('stats:"R80 首裁 94.6% → 返修终裁 100% · 零豁免"', 'stats:"R94 首裁 39/40 → 复裁 40/40 · 零豁免 · 负向对照 7/7"'),
    ('stats:"R80 一次调用族模板批量写盘 · 单轮峰值 44 件"', 'stats:"R94 一次调用写 40 件 / 4,629 行 · T+18 完成"'),
    ('stats:"历史抽检严重缺陷率 13% → 零放行缺陷 · R80 拦截 2 件"', 'stats:"R94 BLOCK 0 / MAJOR 3 全闭环 / 拒收 0 · 回代 40 件零异常"'),
    ('stats:"规划四查 + 磁盘差集前置 · R80 规划 T+4′ 落盘"', 'stats:"词根饱和度查重 6/6 命中真空域 · R94 规划 T+15′ 落盘"'),
]:
    if old in s:
        s = s.replace(old, new)
    else:
        print('MISS led:', old[:40])

# ---------- 6. ledgers 游标 ----------
s = s.replace('["PLC_EXPERT_EVOLUTION","编码席 · 主游标","R490"', '["PLC_EXPERT_EVOLUTION","编码席 · 主游标","R789"')
s = s.replace('["DIRECTOR_EVOLUTION","主控席（架构线）","R231"', '["DIRECTOR_EVOLUTION","主控席（架构线）","R789"')
s = s.replace('["OSS_HUNTER_EVOLUTION","开源供料席","R474+"', '["OSS_HUNTER_EVOLUTION","开源供料席","R789"')
s = s.replace('["COMPILE_VERIFIER_EVOLUTION","编译闸席","R476"', '["COMPILE_VERIFIER_EVOLUTION","编译闸席","R789"')
s = s.replace('["QA_DEDUP_EVOLUTION","审校去重席","持续"', '["QA_DEDUP_EVOLUTION","审校去重席","R789"')
s = s.replace('"闸位清单 / 数组声明访问同构 / 换算族写前查重"', '"重复声明扫全声明名 / 冻结须使能保持 / 跨拍状态随撤销清零"')
s = s.replace('"撞名四查 / 磁盘差集前置 / MAJOR 处置口径统一"', '"词根饱和度查重 / P0 只带 2 项 / 回归非裁决须标注"')
s = s.replace('"短查询策略 / OSCAT 黄区借骨换道"', '"通道枯竭取证 / MIT 洗白识别 / codeload 整包改造"')
s = s.replace('"find_def_file 兜底 / 预筛告警两条建议"', '"扫描器须自证 / 缓存 PASS 不算验证 / L1 不可替代 L2"')
s = s.replace('"误杀判例 / 语义同义召回 / 词根分搜"', '"代数值回代法 / 承诺语义一致性 / 跨拍状态生命周期"')

# ---------- 7. bottles / todos / today ----------
bt = """  bottles:[
    ["R94","供料枯竭：净增 0（目标 ≥8），通道三重故障","search 401 + 点名仓 404 + contents API 每文件 1 配额；改 codeload 整包解包，R95 P0"],
    ["R94","规划耗时占 43% 墙钟（15′/35′）","词根饱和度检索 + 四族命名查重为必要动作，R95 脚本固化"],
    ["R94","遗留 P0 连续 2~6 轮未动（ENUM 清账 / 推送 / 看板）","清单过载是根因：每轮硬性只带 2 项，其余进待办池"]
  ],
  todos:[
    ["P0","供料通道改造：codeload 整包 + 二进制工程解包；修 oss_harvest.py 三缺陷"],
    ["P0","跨拍状态全库扫查（R17/R18 候选）：快照未随 xStop 清零 + 计时器 IN 未与许可做与"],
    ["P1","库内 9 组重名 ENUM 清账（挂账第 6 轮）"],
    ["P1","累计 279 件推送 + 远端默认分支 main 的 rebase（R93 卡在 ff 拒绝）"],
    ["P1","REAL_TO_UDINT(x*1000) 无上限钳位全库扩面（R789 触发）"],
    ["P2","dl_gate.py 默认不跑 F_DECL；指纹库与 .bak 归并；徽章刷新移交云端 CI"]
  ],
  today:[["R91",40,"10:23 → 10:52","29′","简单 36 + 复杂 4 · L2 40/40 · 当日 158"],["R92",40,"12:55 → 14:30","95′","简单 36 + 复杂 4 · 复裁抓出修复引入 2 处新缺陷 · 当日 198"],["R93",39,"15:43 → 16:28","45′","简单 35 + 复杂 4 · 拒收 1（真重复）· 当日 237"],["R94",40,"18:26 → 19:05","39′","简单 34 + 复杂 6 · 首裁 39P/1F → 复裁 40P · 当日 316/300 达标"]],"""
s = re.sub(r'  bottles:\[.*?\n  \],\n  todos:\[.*?\n  \],\n  today:\[.*?\],', bt, s, count=1, flags=re.S)
assert 'R94' in s and '供料枯竭' in s

# ---------- 8. ticker ----------
tk = ["FB_DL_ReMixerSettlerSeq · 混合澄清槽串级（R94）", "FC_DL_ReStripAcidDosageCalc · 反萃酸耗三段单位链（R94）",
      "FB_DL_CathodeKilnZoneSeq · 辊道窑多温区（R94）", "FC_DL_CathodeO2PartialPressureCalc · 氧分压换算（R94）",
      "FB_DL_WebGuideEpcSeq · EPC 纠偏闭环（R94）", "FC_DL_WebSlitWidthCalc · 分切条数与边料（R94）",
      "FC_DL_InsulationThicknessCalc · 反求保温厚度（R94）", "FB_DL_HeatTraceCtrlSeq · 电伴热温控（R94）"]
new_tk = '  ticker:[' + ",".join('"%s"' % t for t in tk) + ']'
s = re.sub(r'  ticker:\[.*?\]', new_tk, s, count=1, flags=re.S)

# ---------- 9. KPI 卡 + 圆环 + 一致性 + footer ----------
s = s.replace('data-cnt="1490"', 'data-cnt="%d"' % TOTAL)
s = s.replace('data-cnt="82"', 'data-cnt="%d"' % today_n)
s = s.replace('data-cnt="14.9" data-dec="1"', 'data-cnt="%s" data-dec="1"' % PCT)
s = s.replace('class="s"><!--pnid:ZlHTS0qf3igAzGarurRchm-->达成 14.9% · 最近入库 R80',
              'class="s"><!--pnid:ZlHTS0qf3igAzGarurRchm-->达成 %s%% · 最近入库 R94' % PCT)
s = s.replace('数据截至 2026-11-24 21:42 · 数据源 INDEX_REGISTRY.json（1,725 件 / 今日 317）· R86 已完成（当日 317/300，105.7%）· SFT 语料 1,764 行',
              '数据截至 2026-11-25 19:05 · 数据源 INDEX_REGISTRY.json（%d 件 / 今日 %d）· R94 已完成（当日 %d/300，105.3%%）· SFT 语料 %d 行' % (TOTAL, today_n, today_n, jl))
s = s.replace('registry = .st 文件数 = 1,490（diff 0）', 'registry = .st 文件数 = %d（diff 0）' % TOTAL)
s = s.replace('1,490 / 10,000', '{:,} / 10,000'.format(TOTAL))
s = s.replace('<!--pnid:WeBfziEljGrsDhIBecHxuZ-->8,510', '<!--pnid:WeBfziEljGrsDhIBecHxuZ-->{:,}'.format(REMAIN))
s = s.replace('今日产出（11-24）', '今日产出（11-25）')
s = s.replace('R79 +44 / R80 +37 · 缺口 218', 'R94 +40 · 当日 %d/300 已达标' % today_n)
s = s.replace('data-w="27.3"', 'data-w="100"')
s = s.replace('data-w="14.9"', 'data-w="%s"' % PCT)
s = s.replace('今日轮次时间线（11-24）', '今日轮次时间线（11-25）')
s = s.replace('今日累计 <b style="color:var(--amber)">82/300</b> · 距目标缺口 218 · 当日还剩约 6 轮窗口',
              '今日累计 <b style="color:var(--amber)">%d/300</b> · 已达标（105.3%%）· 当日 7 轮' % today_n)

io.open(W, 'w', encoding='utf-8').write(s)
print('WROTE ok, len', len(s))
for probe in ['2,041', '20.4', str(TOTAL), 'R94']:
    print('probe', probe, s.count(probe))
