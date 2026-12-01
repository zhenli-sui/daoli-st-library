import re
p = r'C:/Library/DL_Motion/FB_DL_SmtMountHeadAxisLimit.st'
s = open(p, encoding='utf-8').read()
s = s.replace("    fZActMm      : REAL := 1.98;    // Z 位置反馈 [mm] / Z position feedback [mm]",
              "    fZPosFbMm    : REAL := 1.98;    // Z 位置反馈 [mm] / Z position feedback [mm]")
s = s.replace("    fThetaActDeg : REAL := 88.5;    // θ 角反馈 [°] / Theta feedback [deg]",
              "    fThetaFbDeg  : REAL := 88.5;    // θ 角反馈 [°] / Theta feedback [deg]")
s = s.replace("    _fZCmd   := fZActMm;", "    _fZCmd   := fZPosFbMm;")
s = s.replace("OR (fZActMm <> fZActMm) OR (fThetaActDeg <> fThetaActDeg) OR (fForceActN <> fForceActN)",
              "OR (fZPosFbMm <> fZPosFbMm) OR (fThetaFbDeg <> fThetaFbDeg) OR (fForceActN <> fForceActN)")
s = s.replace("OR ((fZActMm - fZActMm) <> (fZActMm - fZActMm))",
              "OR ((fZPosFbMm - fZPosFbMm) <> (fZPosFbMm - fZPosFbMm))")
s = s.replace("OR ((fThetaActDeg - fThetaActDeg) <> (fThetaActDeg - fThetaActDeg))",
              "OR ((fThetaFbDeg - fThetaFbDeg) <> (fThetaFbDeg - fThetaFbDeg))")
s = s.replace("bInPos       := bEnable AND (ABS(_fZTmp - fZActMm) <= fZTolMm)",
              "bInPos       := bEnable AND (ABS(_fZTmp - fZPosFbMm) <= fZTolMm)")
s = s.replace("AND (ABS(_fThTmp - fThetaActDeg) <= fThetaTolDeg);   // 双轴到位判据",
              "AND (ABS(_fThTmp - fThetaFbDeg) <= fThetaTolDeg);   // 双轴到位判据，判据取反馈引脚")
open(p, 'w', encoding='utf-8').write(s)
for i, l in enumerate(s.split('\n'), 1):
    if 'fZActMm' in l or 'fThetaActDeg' in l or 'fZPosFbMm' in l or 'fThetaFbDeg' in l:
        print(i, l.strip()[:120])
