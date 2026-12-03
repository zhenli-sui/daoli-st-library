# -*- coding: utf-8 -*-
"""R98 收口：R97 遗留 S4+S5 双 PASS 件入库
用法: python r98_closeout.py <accepted_json>  (accepted_json = [{name,cat,kind,cmplx,fn,tier},...])
"""
import json, os, sys, datetime, io, glob
from collections import Counter

LIB = r'C:\Library'
REG = os.path.join(LIB, 'INDEX_REGISTRY.json')
JSONL = os.path.join(LIB, '_AI_Training_Dataset', 'daoli_st_sft_dataset.jsonl')
ROUND = 'R98'
NOW = datetime.datetime.now().astimezone().isoformat(timespec='seconds')

items = json.load(open(sys.argv[1], encoding='utf-8'))
reg = json.load(open(REG, encoding='utf-8'))
comps = reg['components']
have = {c['name'] for c in comps}
disk = {os.path.basename(p)[:-3]: p for p in glob.glob(os.path.join(LIB, 'DL_*', '*.st'))}

def read(p):
    with io.open(p, encoding='utf-8') as f:
        return f.read()

now_added, skipped = [], []
for it in items:
    name = it['name']
    if name in have:
        skipped.append(name + ' (IN_REG)'); continue
    if name not in disk:
        skipped.append(name + ' (NO_FILE)'); continue
    comps.append({
        'name': name,
        'category': it['cat'],
        'type': it['kind'],
        'file_path': disk[name],
        'function_tags': [it['cat'].replace('DL_', '').lower(), 'clean-room', 'r97', 'factory',
                          it.get('fn', ''), it.get('cmplx', '')],
        'complexity': it.get('cmplx', ''),
        'lines': len(read(disk[name]).splitlines()),
        'l2_status': 'l2-pass',
        'registered_at': NOW,
        'origin': {'mode': 'internal',
                   'source': '道莅原创（clean-room 自研）',
                   'license': 'MIT',
                   'ref_tag': 'R97-' + it['cat']},
        'round': ROUND,
        'description': ('%s；S4 L1/L2 44/44 PASS，S5 审校 PASS（R97 遗留收尾入库）' % it.get('fn', name)),
    })
    have.add(name)
    now_added.append(it)

# 写 registry
reg['version'] = 'v2.89.0'
reg['library_version'] = '2.89.0'
reg['last_updated'] = NOW
reg['total_components'] = len(comps)
reg['counts'] = {k: Counter(c['category'] for c in comps)[k]
                 for k in ['DL_Base', 'DL_MathData', 'DL_Algo', 'DL_Device', 'DL_Motion', 'DL_Process']}
assert sum(reg['counts'].values()) == len(comps)
with io.open(REG, 'w', encoding='utf-8') as f:
    json.dump(reg, f, ensure_ascii=False, indent=1)

# JSONL 追加
n0 = sum(1 for _ in io.open(JSONL, encoding='utf-8'))
added = 0
with io.open(JSONL, 'a', encoding='utf-8', newline='\n') as f:
    for it in now_added:
        name = it['name']
        src = read(disk[name])
        cx = it.get('cmplx', 'C1')
        kind_cn = '功能块' if it['kind'] == 'FB' else '函数'
        inst = (f"在{it['cat']}工段的控制程序中，需要实现「{it.get('fn', name)}」标准件（{name}）。"
                f"现场约束：① 配置参数与模拟量输入可能出现 NaN/Inf 或超量程，必须逐项入闸，禁止用 `IF x > lim` "
                f"对 NaN 判假即放行的写法；② 所有除法必须在分母侧先判零；③ 状态机必须 ENUM+CASE 且带 ELSE 兜底，"
                f"复位先清锁存再判条件；④ 同一输出变量单点赋值，兜底分支清到安全侧；⑤ 变量同行中英双语注释并标单位；"
                f"⑥ 纯 IEC 61131-3 跨平台语法，禁 GVL/物理地址/PROPERTY/构造式类型转换。输出须可直接编译，"
                f"异常工况回落安全默认值并给有效性标志。请用 IEC 61131-3 ST 实现该{kind_cn}。")
        if it['kind'] == 'FB' or cx in ('C3', 'C4', 'C5'):
            thought = ("架构：输入域收敛→核心计算→域限幅→出口复检五段式；状态机 ENUM+CASE 带 ELSE 兜底，"
                       "定时器块首无条件刷新且与本相许可 AND；故障请求位+锁存位两段式，段末唯一锁存点。"
                       "防错：分母先判零，NaN/Inf 用 `NOT(x<=lim)`/`x<>x` 捕获，出口未过闸即回落安全值；"
                       "撤使能同时复位 TON.IN 与相计数（R20）；保持量给安全侧显式初值（R21）；"
                       "先算动作意图最后统一过出口闸（R22）。解耦：不引用未 PASS 他件，所需逻辑内联；"
                       "量纲换算系数写清并手算回代（R23）。")
        else:
            thought = ("架构：预置默认→早退非法→主体计算→出口复检四段式；分母先判零，结果做物理域钳位。"
                       "防错：NaN/Inf 用区间判据拦截 fail-open，负结果不静默钳零而报语义异常；"
                       "量纲换算系数写清并手算典型输入→输出（R23）。解耦：纯函数式无内部状态，"
                       "所有输入显式列接口，便于多工位并行调用与参数扫描标定。")
        row = {'instruction': inst, 'architecture_thought': thought, 'output': src,
               'meta': {'name': name, 'category': it['cat'], 'type': it['kind'],
                        'complexity': cx, 'round': ROUND, 'license': 'MIT',
                        'origin': 'clean-room', 'source_round': 'R97'}}
        f.write(json.dumps(row, ensure_ascii=False) + '\n')
        added += 1

n1 = sum(1 for _ in io.open(JSONL, encoding='utf-8'))
st = sum(1 for d in ['DL_Base', 'DL_MathData', 'DL_Algo', 'DL_Device', 'DL_Motion', 'DL_Process']
         for _ in glob.glob(os.path.join(LIB, d, '*.st')))
print('ADDED', len(now_added), 'SKIPPED', skipped)
print('REGISTRY', len(comps), reg['counts'])
print('JSONL', n0, '->', n1, 'diff', n1 - len(comps))
print('ST_FILES', st, 'REG_MINUS_ST', len(comps) - st)
