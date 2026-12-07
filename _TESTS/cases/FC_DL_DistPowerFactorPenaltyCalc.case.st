PROGRAM TC_FC_DL_DistPowerFactorPenaltyCalc
VAR
    r : REAL;
    rPf_o : REAL;
    rAdjustPct_o : REAL;
    rAdjustYuan_o : REAL;
    nGrade_o : INT;
    bPenalty_o : BOOL;
END_VAR
r := FC_DL_DistPowerFactorPenaltyCalc(rActiveKwh := 1.0, rReactiveKwh := 1.0, rStdPf := 1.0, rBaseFeeYuan := 1.0, rPf => rPf_o, rAdjustPct => rAdjustPct_o, rAdjustYuan => rAdjustYuan_o, nGrade => nGrade_o, bPenalty => bPenalty_o);
END_PROGRAM
