PROGRAM TC_FC_DL_CeramicTileFlatnessGrade
VAR
    r : BOOL;
    rWarpPct_o : REAL;
    nGrade_o : INT;
    bConcave_o : BOOL;
    rDiffMm_o : REAL;
END_VAR
r := FC_DL_CeramicTileFlatnessGrade(rCenterMm := 1.0, rCornerAvgMm := 1.0, rEdgeMm := 1.0, rGradeALim := 1.0, rGradeBLim := 1.0, rWarpPct => rWarpPct_o, nGrade => nGrade_o, bConcave => bConcave_o, rDiffMm => rDiffMm_o);
END_PROGRAM
