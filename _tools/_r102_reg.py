import json, os, io, re, datetime

ROOT = r'C:\Library'
DAY = r'C:\Library\_Staging_Raw\2026-12-01'
targets = json.load(open(os.path.join(DAY, 'r102_targets.json'), encoding='utf-8'))
reg_path = os.path.join(ROOT, 'INDEX_REGISTRY.json')
reg = json.load(open(reg_path, encoding='utf-8'))
existing = {c['name'] for c in reg['components']}

# S5 判定：38 件直入 + 2 件 S6 修复后复裁 PASS
FIXED = {'FB_DL_BofLadleTiltAxisLimit','FB_DL_GalvZincPotTempCtrl','FC_DL_GalvCoatingMassCalc','FB_DL_GasifHeatupSeq','FB_DL_BofBlowCycleSeq','FB_DL_GrainVentCycleSeq'}

now = datetime.datetime.now().astimezone().replace(microsecond=0).isoformat()
added, skipped = [], []

jlines = []
for t in targets:
    name, cat = t['name'], t['category']
    cplx = t['complexity']
    if isinstance(cplx, int):
        cplx = 'C%d' % cplx
    else:
        cplx = str(cplx).upper().replace('C','C')
        if not cplx.startswith('C'): cplx = 'C' + cplx
    path = os.path.join(ROOT, cat, name + '.st')
    if not os.path.exists(path):
        skipped.append((name, 'NO_FILE')); continue
    if name in existing:
        skipped.append((name, 'DUP')); continue
    src = io.open(path, encoding='utf-8', errors='replace').read()
    lines = src.count('\n') + 1
    typ = re.split(r'_', name)[0] if not name.startswith('FB_') else 'FB'
    if name.startswith('FB_'): typ = 'FB'
    elif name.startswith('FC_'): typ = 'FC'
    elif name.startswith('I_'): typ = 'I'
    elif name.startswith('ST_'): typ = 'ST'
    elif name.startswith('E_'): typ = 'E'
    entry = {
        'name': name, 'category': cat, 'type': typ,
        'file_path': path, 'function_tags': ['r102', t.get('source_tag', 'clean-room'), 'factory', cplx.lower()],
        'complexity': cplx, 'lines': lines, 'l2_status': 'l2-pass', 'registered_at': now,
        'origin': {'mode': 'internal', 'source': '\u9053\u8385\u539f\u521b\uff08clean-room \u81ea\u7814\uff09', 'license': 'MIT', 'ref_tag': 'R102-' + cat},
        'round': 'R102', 'description': t['function'][:180]
    }
    reg['components'].append(entry); existing.add(name); added.append(name)

    # JSONL SFT 三字段
    head = '\n'.join(src.split('\n')[:12])
    instr = ("\u5de5\u4e1a\u73b0\u573a\u9700\u6c42\uff1a\u9700\u8981\u4e00\u4e2a {c} \u7c7b\u7684 IEC 61131-3 \u6807\u51c6\u529f\u80fd\u5757/\u51fd\u6570\uff0c\u5b9e\u73b0\u300c{f}\u300d\u3002"
             "\u8fb9\u754c\u6761\u4ef6\uff1a\u8f93\u5165\u5e94\u654c\u5bf9\u73af\u5883\uff08NaN/Inf/\u96f6\u9664/\u8d8a\u754c/\u4f20\u611f\u5668\u65ad\u7ebf\uff09\uff0c"
             "\u4e0a\u7535\u521d\u503c\u5fc5\u987b\u843d\u5b89\u5168\u4fa7\uff1b\u4e0d\u5f97\u4f9d\u8d56\u5168\u5c40\u53d8\u91cf\u4e0e\u7269\u7406\u5730\u5740\uff1b"
             "\u5fc5\u987b\u53ea\u7528 IEC 61131-3 \u7b2c\u4e09\u7248\u8bed\u6cd5\uff0c\u80fd\u5728 RuSTy/MatIEC \u4e0a\u7f16\u8bd1\u901a\u8fc7\u3002"
             ).format(c=cat, f=t['function'])

    arch = ("\u7b97\u6cd5\u9009\u578b\uff1a\u6309\u5de5\u827a\u673a\u7406\u9009\u7528\u8ba1\u7b97\u5f0f/METHOD\uff0c\u7cfb\u6570\u4e0e\u91cf\u7eb2\u5199\u6b7b\u5728\u5e38\u91cf\u533a\u4fbf\u4e8e\u6807\u5b9a\u3002"
            "\u72b6\u6001\u673a\uff1a\u82e5\u4e3a\u987a\u63a7\u4ef6\uff0c\u7528 ENUM + CASE + ELSE \u515c\u5e95\uff0c\u8fc1\u76f8\u5355\u70b9\u3001\u65e0\u53cc\u91cd\u8fc1\u79fb\u3002"
            "\u9632\u9519\u8bbe\u8ba1\uff1a\u91c7\u7528\u300c\u5165\u53c2 \u222a \u4e2d\u95f4\u91cf \u222a \u51fa\u53e3\u300d\u4e09\u96c6\u5408\u975e\u6709\u9650\u95f8\uff0c\u6545\u969c\u65f6\u5c06\u5b9e\u503c\u51fa\u53e3\u6539\u5199\u4e3a\u5b89\u5168\u503c\uff0c"
            "\u7981\u6b62 NaN/Inf \u76f4\u7a7f\uff1b\u4e0d\u7528\u65e9\u9000 RETURN\uff0c\u6539\u7528\u6545\u969c\u6807\u5fd7\u7d2f\u52a0\u3001\u6bb5\u5c3e\u5355\u70b9\u51b3\u7b56\u51fa\u53e3\uff0c"
            "\u907f\u514d\u65e9\u9000\u51bb\u7ed3\u51fa\u53e3\u5b9e\u503c\u3002OOP \u89e3\u8026\uff1a\u8bbe\u8ba1\u4e3a\u65e0\u72b6\u6001 FC \u6216\u81ea\u6301 FB\uff0c\u4e0d\u5f15\u7528\u5176\u4ed6\u672a PASS \u4ef6\uff0c\u53ef\u72ec\u7acb\u5b9e\u4f8b\u5316\u3002"
            "\u5f52\u4e00\u5316\uff1a\u6240\u6709\u4fdd\u6301\u91cf\u7ed9\u5b89\u5168\u4fa7\u663e\u5f0f\u521d\u503c\uff0c\u4f7f\u80fd\u64a4\u9500\u4e0e\u590d\u4f4d\u6e05\u96f6\u9501\u5b58\u91cf\u5e76\u540c\u6b65\u590d\u4f4d TON.IN \u4e0e\u76f8\u8ba1\u6570\u3002")

    jlines.append(json.dumps({
        'instruction': instr, 'architecture_thought': arch, 'output': src,
        'meta': {'name': name, 'category': cat, 'complexity': cplx, 'round': 'R102',
                 'license': 'MIT', 'provenance': 'clean-room', 'l2': 'l2-pass'}
    }, ensure_ascii=False))

reg['total_components'] = len(reg['components'])
reg['last_updated'] = now
cnt = {}
for c in reg['components']:
    cnt[c['category']] = cnt.get(c['category'], 0) + 1
reg['counts'] = cnt
json.dump(reg, open(reg_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

with io.open(os.path.join(ROOT, '_AI_Training_Dataset', 'daoli_st_sft_dataset.jsonl'), 'a', encoding='utf-8') as f:
    for l in jlines:
        f.write(l + '\n')

print('ADDED', len(added), 'SKIPPED', len(skipped))
print('SKIPPED_DETAIL', skipped)
print('TOTAL', reg['total_components'])
print('COUNTS', cnt)
