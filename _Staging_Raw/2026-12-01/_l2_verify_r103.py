import subprocess, time, os, sys, json

R = '_tools/rusty/plc.exe'
STUB = '_tools/rusty/iec_std_stub.st'
deps = sorted([os.path.join(r, f) for r, _, fs in os.walk('_tools/rusty/_iface_stubs') for f in fs if f.endswith('.st')])
print('deps', len(deps))

tests = ['DL_Motion/FC_DL_CasterOscWaveformCalc.st',
         'DL_Algo/FC_DL_AsphaltGradationPassCalc.st',
         'DL_Process/FB_DL_AsuColdBoxCooldownSeq.st']
for t in tests:
    t0 = time.time()
    p = subprocess.run([R, '--check', '--error-format', 'clang', STUB] + deps + [t],
                       capture_output=True, text=True, encoding='utf-8', errors='ignore')
    msg = (p.stdout or p.stderr).replace('\n', ' ')[:140]
    print('%-58s rc=%d %5.2fs  %s' % (t, p.returncode, time.time() - t0, msg))

os.makedirs('_Staging_Raw/2026-12-01/_neg', exist_ok=True)
src = open('DL_Motion/FC_DL_CasterOscWaveformCalc.st', encoding='utf-8').read()

neg = src.replace('END_FUNCTION', 'END_FUNCTIONX', 1)
open('_Staging_Raw/2026-12-01/_neg/neg1.st', 'w', encoding='utf-8').write(neg)
p = subprocess.run([R, '--check', '--error-format', 'clang', STUB] + deps + ['_Staging_Raw/2026-12-01/_neg/neg1.st'],
                   capture_output=True, text=True, encoding='utf-8', errors='ignore')
print('NEG1 结构破坏      rc=%d  %s' % (p.returncode, (p.stdout or p.stderr).replace('\n', ' ')[:100]))

neg2 = src.replace(': REAL;', ': REALX;', 1)
open('_Staging_Raw/2026-12-01/_neg/neg2.st', 'w', encoding='utf-8').write(neg2)
p = subprocess.run([R, '--check', '--error-format', 'clang', STUB] + deps + ['_Staging_Raw/2026-12-01/_neg/neg2.st'],
                   capture_output=True, text=True, encoding='utf-8', errors='ignore')
print('NEG2 类型未定义    rc=%d  %s' % (p.returncode, (p.stdout or p.stderr).replace('\n', ' ')[:100]))

neg3 = src.replace(': =', ':=', 1) if False else src.replace(':=', ':', 1)
open('_Staging_Raw/2026-12-01/_neg/neg3.st', 'w', encoding='utf-8').write(neg3)
p = subprocess.run([R, '--check', '--error-format', 'clang', STUB] + deps + ['_Staging_Raw/2026-12-01/_neg/neg3.st'],
                   capture_output=True, text=True, encoding='utf-8', errors='ignore')
print('NEG3 赋值符破坏    rc=%d  %s' % (p.returncode, (p.stdout or p.stderr).replace('\n', ' ')[:100]))
