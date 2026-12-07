PROGRAM TC_FC_DL_DistFeederLoadBalanceCalc
VAR
    r : BOOL;
    rAvgKva_o : REAL;
    rImbPct_o : REAL;
    nHeaviest_o : INT;
    rMaxUtilPct_o : REAL;
    rShiftKva_o : REAL;
    bBalanced_o : BOOL;
END_VAR
r := FC_DL_DistFeederLoadBalanceCalc(aLoadKva := [1.0, 1.0, 1.0, 1.0], rRatedKva := 1.0, rAvgKva => rAvgKva_o, rImbPct => rImbPct_o, nHeaviest => nHeaviest_o, rMaxUtilPct => rMaxUtilPct_o, rShiftKva => rShiftKva_o, bBalanced => bBalanced_o);
END_PROGRAM
