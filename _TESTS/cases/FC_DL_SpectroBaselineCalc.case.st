PROGRAM TC_FC_DL_SpectroBaselineCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    arCorrected_o : T_DL_SpecVec256;
    rOffset_o : REAL;
    rSlope_o : REAL;
    bDriftAlarm_o : BOOL;
END_VAR
r := FC_DL_SpectroBaselineCalc(0, 0, 1, 1.0, bValid_o, arCorrected_o, rOffset_o, rSlope_o, bDriftAlarm_o);
END_PROGRAM
