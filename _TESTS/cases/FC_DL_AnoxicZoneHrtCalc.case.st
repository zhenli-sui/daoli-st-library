PROGRAM TC_FC_DL_AnoxicZoneHrtCalc
VAR
    r : BOOL;
    fFlowThru_o : REAL;
    fVolEff_o : REAL;
    fHrtH_o : REAL;
    fVolNeed_o : REAL;
    fShort_o : REAL;
    bHrtOk_o : BOOL;
    bInputOk_o : BOOL;
END_VAR
r := FC_DL_AnoxicZoneHrtCalc(fQ := 1.0, fVolGeom := 1.0, fEffRatio := 1.0, fRInternal := 1.0, fHrtTarget := 1.0, bModeVolNeeded := TRUE, fFlowThru => fFlowThru_o, fVolEff => fVolEff_o, fHrtH => fHrtH_o, fVolNeed => fVolNeed_o, fShort => fShort_o, bHrtOk => bHrtOk_o, bInputOk => bInputOk_o);
END_PROGRAM
