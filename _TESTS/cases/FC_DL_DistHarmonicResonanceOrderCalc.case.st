PROGRAM TC_FC_DL_DistHarmonicResonanceOrderCalc
VAR
    r : REAL;
    rResOrder_o : REAL;
    rAmpFactor_o : REAL;
    rMarginPct_o : REAL;
    bNearResonance_o : BOOL;
    bThdOverLimit_o : BOOL;
END_VAR
r := FC_DL_DistHarmonicResonanceOrderCalc(rScMva := 1.0, rQcKvar := 1.0, nOrderH := 1, rThdMeasPct := 1.0, rThdLimitPct := 1.0, rResOrder => rResOrder_o, rAmpFactor => rAmpFactor_o, rMarginPct => rMarginPct_o, bNearResonance => bNearResonance_o, bThdOverLimit => bThdOverLimit_o);
END_PROGRAM
