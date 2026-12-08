PROGRAM TC_FC_DL_McToolBreakPowerDrop
VAR
    rPowerNow : REAL;
    rPowerRef : REAL;
    rDropRatio : REAL;
    nHoldNeed : INT;
    rLoadFloor : REAL;
    nHoldNow : INT;
    rDropPct_o : REAL;
    nHoldOut_o : INT;
    bSuspect_o : BOOL;
END_VAR
FC_DL_McToolBreakPowerDrop(rPowerNow := 1.6, rPowerRef := 4.2, rDropRatio := 0.35, nHoldNeed := 5, rLoadFloor := 2.0, nHoldNow := 4, rDropPct => rDropPct_o, nHoldOut => nHoldOut_o, bSuspect => bSuspect_o);
END_PROGRAM
