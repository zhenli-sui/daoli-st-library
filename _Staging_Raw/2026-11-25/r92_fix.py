import io, re, sys

def rd(p):
    return io.open(p, encoding='utf-8').read()

def wr(p, s):
    io.open(p, 'w', encoding='utf-8', newline='\n').write(s)

log = []

# ---- 1) FB_DL_BushingDrawStartSeq: DRIP/ATTACH/RAMP/BREAK 补「使能撤销」安全出口 ----
p = r'C:\Library\DL_Device\FB_DL_BushingDrawStartSeq.st'
s = rd(p)
phases = ['DRIP', 'ATTACH', 'RAMP', 'BREAK']
for ph in phases:
    head = 'E_DL_DrawStartPhase.%s:\n    IF _bFault THEN\n        _ePhase := E_DL_DrawStartPhase.FAULT;' % ph
    if head not in s:
        log.append('MISS ' + ph)
        continue
    # 定位该相 FAULT 赋值行的行尾
    idx = s.index(head)
    # 找到该行结束
    line_end = s.index('\n', s.index('// 故障优先', idx))
    ins = ('\n    ELSIF NOT xEnable THEN\n'
           '        _ePhase := E_DL_DrawStartPhase.IDLE;        '
           '// 使能撤销回空闲（安全侧，R92 修）/ Enable dropped to IDLE')
    s = s[:line_end] + ins + s[line_end:]
    log.append('OK ' + ph)
wr(p, s)

# ---- 2) FB_DL_AgvPathTrackSeq: 距离比例速度加非负钳位 ----
p = r'C:\Library\DL_Motion\FB_DL_AgvPathTrackSeq.st'
s = rd(p)
old = '        _fSpTar := 0.3 * fDist;                     // 距离比例降速 / Distance speed'
new = ('        IF fDist > 0.0 THEN\n'
       '            _fSpTar := 0.3 * fDist;                 // 距离比例降速 / Distance speed\n'
       '        ELSE\n'
       '            _fSpTar := 0.0;                         // 距离为负/零：零速（R92 修，禁倒车指令）\n'
       '        END_IF')
n1 = s.count(old)
s = s.replace(old, new)
old2 = '        _fSpTar := 0.3 * fDist;                     // 末端贴近降速 / Final approach'
new2 = ('        IF fDist > 0.0 THEN\n'
        '            _fSpTar := 0.3 * fDist;                 // 末端贴近降速 / Final approach\n'
        '        ELSE\n'
        '            _fSpTar := 0.0;                         // 距离为负/零：零速（R92 修）\n'
        '        END_IF')
n2 = s.count(old2)
s = s.replace(old2, new2)
log.append('AGV speed sites: %d + %d' % (n1, n2))
wr(p, s)

# ---- 3) FC_DL_WortAerationRateCalc: 缺省组态落入工艺窗 ----
p = r'C:\Library\DL_Process\FC_DL_WortAerationRateCalc.st'
s = rd(p)
old = '    fAirFlow   : REAL := 20.0;      // 无菌空气流量 [Nm³/h]，域 >= 0 / Sterile air flow [Nm^3/h]'
new = '    fAirFlow   : REAL := 1.2;       // 无菌空气流量 [Nm³/h]，域 >= 0（缺省 1.2 → 约 9 mg/L 落工艺窗，R92 修）/ Sterile air flow [Nm^3/h]'
if old in s:
    s = s.replace(old, new)
    log.append('WortAeration default 20.0 -> 1.2 OK')
else:
    log.append('WortAeration default MISS')
wr(p, s)

print('\n'.join(log))
