PROGRAM TC_FC_DL_RareEarthStageEfficiencyCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rStageEff_o : REAL;
    rStageEffPct_o : REAL;
    bEffLow_o : BOOL;
    rMassBalanceErrPct_o : REAL;
END_VAR
r := FC_DL_RareEarthStageEfficiencyCalc(rAqInConc := 1.0, rAqOutConc := 1.0, rOrgInConc := 1.0, rOrgOutConc := 1.0, rEquilAqConc := 1.0, rMinDelta := 1.0, bValid => bValid_o, rStageEff => rStageEff_o, rStageEffPct => rStageEffPct_o, bEffLow => bEffLow_o, rMassBalanceErrPct => rMassBalanceErrPct_o);
END_PROGRAM
