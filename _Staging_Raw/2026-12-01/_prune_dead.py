import io, os

targets = [
    (r'C:\Library\DL_Motion\FC_DL_CasterOscWaveformCalc.st', ['DL_CWF_INF']),
    (r'C:\Library\DL_Motion\FB_DL_CasterOscSyncGuard.st', ['DL_OSG_DT']),
    (r'C:\Library\DL_Motion\FB_DL_CasterStartCastSeq.st', ['_eLatch', 'DL_CSS_ONE']),
    (r'C:\Library\DL_Motion\FC_DL_SmtTapeIndexCalc.st', ['DL_TIX_EPS']),
    (r'C:\Library\DL_Motion\FC_DL_SmtPickDepthCalc.st', ['DL_PDC_EPS']),
    (r'C:\Library\DL_Motion\FC_DL_SmtVisionOffsetCalc.st', ['DL_VOC_PI', 'DL_VOC_EPS']),
    (r'C:\Library\DL_Algo\FC_DL_AsphaltGradationPassCalc.st', ['DL_AGC_ONE']),
    (r'C:\Library\DL_Algo\FB_DL_AsphaltDrumTempCtrl.st', ['DL_ADT_DT']),
    (r'C:\Library\DL_Algo\FC_DL_AsphaltMixTempWindowCalc.st', ['DL_AMT_LN10']),
    (r'C:\Library\DL_Algo\FB_DL_AsphaltMixDesignSeq.st', ['DL_AMD_EPS']),
    (r'C:\Library\DL_Process\FB_DL_AsuPerliteGuard.st', ['DL_APG_TMIN', 'DL_APG_TMAX']),
    (r'C:\Library\DL_Process\FB_DL_AsuColdBoxCooldownSeq.st', ['DL_CB_CYCLE']),
]

for path, names in targets:
    s = io.open(path, encoding='utf-8').read()
    lines = s.split('\n')
    keep = []
    removed = []
    for ln in lines:
        hit = False
        for nm in names:
            if ln.strip().startswith(nm + ' ') or ln.strip().startswith(nm + '\t'):
                if ':' in ln:
                    hit = True
                    removed.append(nm)
                    break
        if not hit:
            keep.append(ln)
    io.open(path, 'w', encoding='utf-8').write('\n'.join(keep))
    print(os.path.basename(path), 'removed', removed)
