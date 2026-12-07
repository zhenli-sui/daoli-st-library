PROGRAM TC_FC_DL_PharmaAsepticFillingDoseCalc
VAR
    r : BOOL;
    rGrossUl_o : REAL;
    rNetUl_o : REAL;
    rDevPct_o : REAL;
    bInTol_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticFillingDoseCalc(rNeedleIdMm := 1.0, rStrokeMm := 1.0, rResidualUl := 1.0, rTargetUl := 1.0, rTolPct := 1.0, rGrossUl => rGrossUl_o, rNetUl => rNetUl_o, rDevPct => rDevPct_o, bInTol => bInTol_o, bBad => bBad_o);
END_PROGRAM
