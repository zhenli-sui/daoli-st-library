PROGRAM TC_FC_DL_DistTapChangerStepCalc
VAR
    r : INT;
    nSuggestTap_o : INT;
    nDirection_o : INT;
    rDeviationPct_o : REAL;
    bAtLimit_o : BOOL;
    rEstChangePct_o : REAL;
END_VAR
r := FC_DL_DistTapChangerStepCalc(rMeasuredV := 1.0, rTargetV := 1.0, nCurrentTap := 1, nTapMin := 1, nTapMax := 1, rStepPct := 1.0, rDeadbandPct := 1.0, nSuggestTap => nSuggestTap_o, nDirection => nDirection_o, rDeviationPct => rDeviationPct_o, bAtLimit => bAtLimit_o, rEstChangePct => rEstChangePct_o);
END_PROGRAM
