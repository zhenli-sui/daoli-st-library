PROGRAM TC_FC_DL_SimActuatorTravelModel
VAR
    r : BOOL;
    rPosOutPct_o : REAL;
    bSaturated_o : BOOL;
    bInDeadband_o : BOOL;
    rStepPct_o : REAL;
END_VAR
r := FC_DL_SimActuatorTravelModel(rCmdPct := 1.0, rPosFbPct := 1.0, rRatePctS := 1.0, rDtS := 1.0, rDeadbandPct := 1.0, rMinPct := 1.0, rMaxPct := 1.0, rPosOutPct => rPosOutPct_o, bSaturated => bSaturated_o, bInDeadband => bInDeadband_o, rStepPct => rStepPct_o);
END_PROGRAM
