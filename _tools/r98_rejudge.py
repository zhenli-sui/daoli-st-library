# -*- coding: utf-8 -*-
"""R98 复裁：对 S6 修复后的 11 件跑 S4 L2 串行 --no-cache 裁决（主控预筛，正式结论交 S4 席）
用法: python r98_rejudge.py <names.txt>
"""
import subprocess, sys, os, json, time

LIB = r'C:\Library'
names = [l.strip() for l in open(sys.argv[1], encoding='utf-8') if l.strip()]
disk = {}
import glob
for p in glob.glob(os.path.join(LIB, 'DL_*', '*.st')):
    disk[os.path.basename(p)[:-3]] = p

results = []
t0 = time.time()
for name in names:
    if name not in disk:
        results.append({'name': name, 'verdict': 'NO_FILE'}); continue
    cmd = [sys.executable, os.path.join(LIB, '_tools', 'l2_check.py'), disk[name], '--no-cache']
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=60, cwd=LIB)
        out = (r.stdout + r.stderr).strip()
        # 解析 PASS=x FAIL=y
        import re
        m = re.search(r'PASS=(\d+)\s+FAIL=(\d+)', out)
        verdict = 'PASS' if m and m.group(2) == '0' and m.group(1) == '1' else 'FAIL'
        err = ''
        if verdict == 'FAIL':
            lines = [l for l in out.splitlines() if 'E0' in l or 'ERROR' in l or 'FAIL' in l]
            err = ' | '.join(lines[-3:])[:300]
        results.append({'name': name, 'verdict': verdict, 'rc': r.returncode, 'err': err})
        print('%-38s %s' % (name, verdict), flush=True)
    except subprocess.TimeoutExpired:
        results.append({'name': name, 'verdict': 'TIMEOUT'}); print(name, 'TIMEOUT', flush=True)

elapsed = time.time() - t0
pc = sum(1 for r in results if r['verdict'] == 'PASS')
print('\nRESULT %d/%d PASS in %.1fs (%.2fs/件)' % (pc, len(results), elapsed, elapsed/len(results)))
outf = os.path.join(LIB, '_Staging_Raw', '2026-11-30', 'r98_rejudge.json')
json.dump({'total': len(results), 'pass': pc, 'elapsed_s': round(elapsed,1), 'results': results},
          open(outf, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('written', outf)
