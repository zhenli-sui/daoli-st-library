PROGRAM TC_FC_DL_DiagChannelAsymmetryScore
VAR
    r : INT;
    rDeltaAB_o : REAL;
    rScore_o : REAL;
    nVerdict_o : INT;
    bCommonCause_o : BOOL;
END_VAR
r := FC_DL_DiagChannelAsymmetryScore(rChA := 1.0, rChB := 1.0, rRef := 1.0, rSigma := 1.0, rK := 1.0, rDeltaAB => rDeltaAB_o, rScore => rScore_o, nVerdict => nVerdict_o, bCommonCause => bCommonCause_o);
END_PROGRAM
