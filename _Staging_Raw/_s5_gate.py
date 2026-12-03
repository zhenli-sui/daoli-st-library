# -*- coding: utf-8 -*-
import re, os
FILES = """FB_DL_MethanolCatReductionSeq FB_DL_MethanolCrudeFlashSeq FB_DL_MethanolPurgeSeq FB_DL_MethanolRectifierSeq
FB_DL_MethanolSynGasCompressSeq FB_DL_MethanolSynthesisLoopSeq FC_DL_MethanolEquilConvCalc FC_DL_MethanolRecycleRatioCalc
FC_DL_MethanolRefluxRatioCalc FC_DL_MethanolYieldCalc FB_DL_RareEarthMixerSettlerSeq FB_DL_RareEarthOrganicRegenSeq
FB_DL_RareEarthSaponifSeq FB_DL_RareEarthStripSeq FB_DL_RareEarthSxTrainSupervisorSeq FB_DL_RareEarthWashSeq
FC_DL_RareEarthDistributionCalc FC_DL_RareEarthPhaseRatioCalc FC_DL_RareEarthSepFactorCalc FC_DL_RareEarthStageEfficiencyCalc""".split()
BASE = r"C:\Library\DL_Process"
def strip(t):
    out=[];i=0;n=len(t)
    while i<n:
        if t[i:i+2]=='(*':
            j=t.find('*)',i+2); j=n if j<0 else j; out.append(re.sub(r'[^\n]',' ',t[i:j+2])); i=j+2
        elif t[i:i+2]=='//':
            j=t.find('\n',i); j=n if j<0 else j; out.append(' '*(j-i)); i=j
        else: out.append(t[i]); i+=1
    return ''.join(out)
for f in FILES:
    t=open(os.path.join(BASE,f+'.st'),encoding='utf-8').read()
    clean=strip(t)
    ins=[]; blk=None
    for ln,l in enumerate(clean.split('\n'),1):
        s=l.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_TEMP|VAR)\b',s) and blk is None: blk=s.split()[0]; continue
        if re.match(r'^END_VAR',s): blk=None; continue
        if blk=='VAR_INPUT':
            m=re.match(r'^([A-Za-z_]\w*)\s*:\s*(\w+)',s)
            if m: ins.append((m.group(1),m.group(2),ln))
    body=[]; blk=None
    for ln,l in enumerate(clean.split('\n'),1):
        s=l.strip()
        if re.match(r'^(VAR_INPUT|VAR_OUTPUT|VAR_TEMP|VAR)\b',s): blk=1; continue
        if re.match(r'^END_VAR',s): blk=None; continue
        if not blk and s: body.append(s)
    B='\n'.join(body)
    miss=[]
    for n,ty,ln in ins:
        if ty.upper() not in ('REAL','LREAL'): continue
        if not re.search(re.escape(n)+r'\s*=\s*'+re.escape(n), B): miss.append((n,ln))
    print('%-42s REAL_IN=%-2d 未过闸=%s' % (f, len([1 for _,ty,_ in ins if ty.upper() in ('REAL','LREAL')]), miss if miss else 'none'))
