PROGRAM TC_FC_DL_PlasticExtrudMeltPressureDrop
VAR
    r : BOOL;
    rIndex_o : REAL;
    rLeftH_o : REAL;
    bDueOut_o : BOOL;
END_VAR
r := FC_DL_PlasticExtrudMeltPressureDrop(rDpMpa := 1.0, rDpCleanMpa := 1.0, rFlowKgH := 1.0, rRefFlowKgH := 1.0, rDpRateMpaH := 1.0, rLimitMpa := 1.0, rIndex => rIndex_o, rLeftH => rLeftH_o, bDueOut => bDueOut_o);
END_PROGRAM
