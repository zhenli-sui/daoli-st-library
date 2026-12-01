import io, os, glob, re

ROOT = r'C:\Library'
tot_lines = 0
for d in ['DL_Base', 'DL_MathData', 'DL_Algo', 'DL_Device', 'DL_Motion', 'DL_Process']:
    for f in glob.glob(os.path.join(ROOT, d, '*.st')):
        tot_lines += sum(1 for _ in io.open(f, encoding='utf-8', errors='replace'))
print('tot_lines', tot_lines)

cats = {'DL_Base': 266, 'DL_MathData': 483, 'DL_Algo': 252,
        'DL_Device': 392, 'DL_Motion': 234, 'DL_Process': 658}

p = os.path.join(ROOT, 'README.md')
s = io.open(p, encoding='utf-8').read()
s = s.replace('Total%20Components-2245%20%2F%2010%2C000-blue',
              'Total%20Components-2285%20%2F%2010%2C000-blue')
s = re.sub(r'(Level%200%20DL--Base-)\d+(%20open)', r'\g<1>266\g<2>', s)
s = re.sub(r'(Level%200%20DL--MathData-)\d+(%20open)', r'\g<1>483\g<2>', s)
s = re.sub(r'(Level%201%20DL--Algo-)\d+(%20open)', r'\g<1>252\g<2>', s)
s = re.sub(r'(Level%201%20DL--Device-)\d+(%20open)', r'\g<1>392\g<2>', s)
s = re.sub(r'(Level%201%20DL--Motion-)\d+(%20open)', r'\g<1>234\g<2>', s)
s = re.sub(r'(Level%202%20DL--Process-)\d+(%20open)', r'\g<1>658\g<2>', s)
s = re.sub(r'(SFT%20Corpus-)\d+(%20records)', r'\g<1>2324\g<2>', s)
s = re.sub(r'\*\*Total Components: [\d,]+ / 10,000 \([\d.]+%\)\*\*',
           '**Total Components: 2,285 / 10,000 (22.85%)**', s)
s = re.sub(r'\*\*Version: v[\d.]+\*\*', '**Version: v2.92.0**', s)
s = re.sub(r'\*\*SFT \u8bed\u6599: \d+ \u6761\*\*', '**SFT \u8bed\u6599: 2,324 \u6761**', s)
s = re.sub(r'\*\*\u5168\u5e93\u7ea6 [\d,]+ \u884c\uff08\u78c1\u76d8 \.st \u5b9e\u6d4b\u53e3\u5f84\uff09\*\*',
           '**\u5168\u5e93\u7ea6 %s \u884c\uff08\u78c1\u76d8 .st \u5b9e\u6d4b\u53e3\u5f84\uff09**' % format(tot_lines, ','), s)
io.open(p, 'w', encoding='utf-8').write(s)
print('README ok')

CH = '''## v2.92.0 \u2014 R102 \u8f6c\u7089\u70bc\u94a2/\u70ed\u9540\u950c/\u7164\u6c14\u5316/\u7cae\u98df\u4ed3\u50a8 \u56db\u65cf\uff082026-12-01\uff09

- **\u4ea7\u51fa 40 \u4ef6**\uff08\u590d\u6742 C3~C4 4 / \u7b80\u5355 C1~C2 36\uff09\uff0c\u56db\u65cf\u5404 10 \u4ef6\uff1a\u8f6c\u7089\u70bc\u94a2 BOF\u3001\u70ed\u9540\u950c\u9178\u6d17\u7ebf\u3001\u7164\u6c14\u5316\u88c5\u7f6e\u3001\u7cae\u98df\u4ed3\u50a8\u3002\u603b\u5e93 2,245 \u2192 **2,285**\uff0822.85%\uff09\uff0cSFT 2,284 \u2192 **2,324**\u3002
- **\u8d28\u91cf**\uff1aL1 40/40\u3001L2 40/40\uff08\u4e32\u884c --no-cache\uff0c\u5b9e\u6d4b 3.66 s/\u4ef6\uff09\uff1b\u62d2\u6536 0 / \u8c41\u514d 0 / \u672a\u9a8c\u8bc1 0\uff1b\u4e09\u9053\u53bb\u91cd 0 \u62d2\u6536\uff081 \u7ec4\u7b7e\u540d\u540c\u6784\u5224\u6709\u6548\u53d8\u4f53\uff09\uff1bS5 \u4ee3\u6570\u503c\u56de\u4ee3 9 \u4ef6\uff0c7 \u4ef6 0 \u504f\u5dee\u3002
- **S5 \u6293\u51fa 8 \u6761 MAJOR / 4 \u6587\u4ef6**\uff08\u673a\u68c0\u4e0e L2 \u5168\u90e8\u6f0f\u6389\u7684\u771f\u7f3a\u9677\uff09\uff1a`FC_DL_GalvCoatingMassCalc` g\u2192kg \u5e38\u6570\u5dee **1000\u00d7**\uff08\u603b\u950c\u91cf\u504f\u5c0f\u5343\u500d\uff09\uff1b`FB_DL_GasifHeatupSeq` \u5347\u6e29\u65f6\u957f 2 h vs \u7b97\u4f8b 25 h\uff08**12.5\u00d7**\uff09+ \u5355\u62cd\u901f\u7387\u5224\u636e\u65e0\u9a7b\u7559\u7a97\u9996\u62cd\u8bef\u8df3\uff1b`FB_DL_BofBlowCycleSeq` \u975e\u6709\u9650\u95f8\u6f0f 3 \u4e2a\u9608\u503c\u5f15\u811a\u81f4\u94c1\u6e29\u8054\u9501\u9759\u9ed8\u5931\u6548 + SubProbe \u76f8 `eBofBlowProbeFail` \u4e0d\u53ef\u8fbe\uff1b`FB_DL_GrainVentCycleSeq` \u65ad\u70b9\u7eed\u884c TON \u5f52\u96f6\u91cd\u8ba1 1800 s + `bFanFb` \u4ec5 Pre \u76f8\u5224 + 12 \u6b65\u58f0\u660e\u4e0d\u5b9e\uff08\u5b9e\u4e3a 4 \u76f8\uff09\u3002\u5168\u90e8\u7ecf S6 \u5b9a\u70b9\u4fee\u590d \u2192 S4 \u590d\u88c1 4/4 PASS\u3002
- **\u53e6\u4fee 2 \u4ef6**\uff1a`FB_DL_BofLadleTiltAxisLimit` E048\uff08`eCauseLatch` \u6f0f\u4e0b\u5212\u7ebf\uff0c\u4e0e R100 \u540c\u578b\uff09\uff1b`FB_DL_GalvZincPotTempCtrl` \u51fa\u53e3\u95f8\u8bfb `_fSumU` \u6ede\u540e\u4e00\u62cd\u3002
- **\u673a\u68c0\u53e3\u5f84**\uff1a`r19_gate` BLOCK 0 / MAJOR 37\uff0cS4 \u72ec\u7acb\u590d\u6838\u5224 55/57 \u6761\u4e3a\u8bef\u62a5\u2014\u2014\u4f46 S5 \u6307\u51fa\u8fd9\u4e9b\u6587\u4ef6\u91cc\u4ecd\u85cf\u7740 8 \u6761\u771f\u7f3a\u9677\uff0c\u5373**\u673a\u68c0\u8bef\u62a5\u7387\u9ad8 \u2260 \u6587\u4ef6\u65e0\u7f3a\u9677**\uff0cL3 \u4e0e\u4eba\u5de5\u5224\u5e8f\u4e0d\u53ef\u7701\u3002
- \u5168\u8f6e 51 \u5206\u949f\uff08\u7565\u8d85 48\u2032 \u786c\u5207 3\u2032\uff0c\u56e0 S5 \u591a\u6293 8 \u6761 MAJOR \u9700\u4e8c\u6b21 S6 + \u4e8c\u6b21\u590d\u88c1\uff09\uff1b\u4e03\u5e2d\u539f\u751f\u96f6\u515c\u5e95\uff1bS2 \u672a\u89e6\u53d1\uff08\u961f\u5217\u53ef\u7528 134 \u6761\uff09\u3002

'''
p = os.path.join(ROOT, 'CHANGELOG.md')
s = io.open(p, encoding='utf-8').read()
if not s.startswith('## v2.92.0'):
    io.open(p, 'w', encoding='utf-8').write(CH + s)
print('CHANGELOG ok')
