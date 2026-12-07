PROGRAM TC_FC_DL_DiagFalseTripProbabilityCalc
VAR
    r : REAL;
    rStrPer1e6h_o : REAL;
    rMtbfSpuriousH_o : REAL;
    bAcceptable_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_DiagFalseTripProbabilityCalc(rLambdaSafePer1e6h := 1.0, rBeta := 1.0, rTiH := 1.0, nVote := 1, rStrPer1e6h => rStrPer1e6h_o, rMtbfSpuriousH => rMtbfSpuriousH_o, bAcceptable => bAcceptable_o, bValid => bValid_o);
END_PROGRAM
