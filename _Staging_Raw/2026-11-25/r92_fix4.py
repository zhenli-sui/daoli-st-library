# -*- coding: utf-8 -*-
"""R92 复裁后补修：件2 缺省量级 / 件7 码位冲突 + 七相撤使能 / 件6 缺省窗 / 件1,3 注释残留"""
import io, re

log = []

# ---------- 件 2：缺省接种率 10 → 1.0（行业 0.75~1.0），头注释同步 ----------
p = r'C:\Library\DL_Process\FC_DL_YeastPitchRateCalc.st'
s = io.open(p, encoding='utf-8').read()
s = s.replace('    fPitchRate : REAL := 10.0;      // 目标接种率 [百万/mL/°P]，域 > 0 / Pitching rate',
              '    fPitchRate : REAL := 1.0;       // 目标接种率 [百万/mL/°P]，域 > 0，行业 0.75~1.0（R92 复裁修，原 10.0 致量级高 10×）/ Pitching rate')
if '以体积[L]直乘' in s:
    s = s.replace('以体积[L]直乘', '体积按 hL→mL 换算后代入')
    log.append('件2 注释残留已改')
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
log.append('件2 缺省接种率 10.0 -> 1.0')

# ---------- 件 6：缺省风量 1.2 → 1.71（落 8~10 mg/L 窗） ----------
p = r'C:\Library\DL_Process\FC_DL_WortAerationRateCalc.st'
s = io.open(p, encoding='utf-8').read()
s = s.replace('    fAirFlow   : REAL := 1.2;       // 无菌空气流量 [Nm³/h]，域 >= 0（缺省 1.2 → 约 9 mg/L 落工艺窗，R92 修）/ Sterile air flow [Nm^3/h]',
              '    fAirFlow   : REAL := 1.71;      // 无菌空气流量 [Nm³/h]，域 >= 0（缺省 1.71 → 约 9.0 mg/L 落 8~10 工艺窗，R92 复裁修）/ Sterile air flow [Nm^3/h]')
if '1.2 → 约 9 mg/L' in s:
    s = s.replace('1.2 → 约 9 mg/L', '1.71 → 约 9 mg/L')
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
log.append('件6 缺省风量 1.2 -> 1.71')

# ---------- 件 1 / 件 3：头注释旧口径清理 ----------
p = r'C:\Library\DL_Process\FC_DL_CipCausticStrengthCalc.st'
s = io.open(p, encoding='utf-8').read()
n1 = s.count('（碱量差除以 100）')
s = s.replace('（碱量差除以 100）', '（碱量差按 %·L 直接参与衡算，不再除 100）')
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
log.append('件1 注释清理 n=' + str(n1))

p = r'C:\Library\DL_Process\FC_DL_PotlineBathRatioCalc.st'
s = io.open(p, encoding='utf-8').read()
s = s.replace('（以 CR=2 为基准）', '（以 CR=3 冰晶石为基准）')
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
log.append('件3 注释清理')

# ---------- 件 7：码位统一 + 七相撤使能 ----------
p = r'C:\Library\DL_Process\FB_DL_PotlineAnodeChangeSeq.st'
s = io.open(p, encoding='utf-8').read()

# (a) 两处相超时统一归 9323
s = s.replace('        _uFault := 16#0002_9324;                    // 故障级：新极就位超时（R92 补）/ New anode timeout',
              '        _uFault := 16#0002_9323;                    // 故障级：相超时（新极就位，R92 复裁统一归 9323）/ Phase timeout')
s = s.replace('        _uFault := 16#0002_9326;                    // 故障级：覆盖相超时，铺料长通（R92 补）/ Cover timeout',
              '        _uFault := 16#0002_9323;                    // 故障级：相超时（覆盖相，铺料长通，R92 复裁统一归 9323）/ Phase timeout')
# 非法相位兜底保留 9326，但改注释以消歧
s = s.replace('    _uFault := 16#0002_9326;                        // 故障级：非法相位兜底 / Illegal phase id',
              '    _uFault := 16#0002_9326;                        // 故障级：非法相位兜底（唯一占用 9326）/ Illegal phase id')
# 头注释码表更新
s = s.replace('9324 新极未导通｜9325 联锁违例｜9326 相位落 ELSE 兜底｜9327 信息级换极完成。',
              '9323 相超时（各相通用）｜9324 新极未导通｜9325 联锁违例｜9326 非法相位落 ELSE 兜底｜9327 信息级换极完成。')
log.append('件7 码位统一')

# (b) 七相补撤使能出口：UNCLAMP/LIFT/WITHDRAW/NEWANODE/CLAMP/COVER/VERIFY
phases = ['UNCLAMP', 'LIFT', 'WITHDRAW', 'NEWANODE', 'CLAMP', 'COVER', 'VERIFY']
cnt = 0
for ph in phases:
    head = 'E_DL_AnodeChangePhase.' + ph + ':\n'
    i = s.find(head)
    if i < 0:
        log.append('MISS ' + ph); continue
    # 在该相内定位第一个 _bFault 分支的 FAULT 赋值行尾
    seg_end = s.find('\nE_DL_AnodeChangePhase.', i + len(head))
    if seg_end < 0:
        seg_end = s.find('\nEND_CASE', i)
    seg = s[i:seg_end]
    m = re.search(r'IF _bFault THEN\n\s+_ePhase := E_DL_AnodeChangePhase\.FAULT;[^\n]*\n', seg)
    if not m:
        log.append('NOPAT ' + ph); continue
    pos = i + m.end()
    ins = ('    ELSIF NOT xEnable THEN\n'
           '        _ePhase := E_DL_AnodeChangePhase.IDLE;      '
           '// 使能撤销回空闲（安全侧，R92 复裁补）/ Enable dropped\n')
    s = s[:pos] + ins + s[pos:]
    cnt += 1
log.append('件7 撤使能补相数 = ' + str(cnt))

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)

print('\n'.join(log))
