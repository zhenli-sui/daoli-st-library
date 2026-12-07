PROGRAM TC_FC_DL_DiagProofTestIntervalCalc
VAR
    r : BOOL;
    fMaxIntervalH_o : REAL;
    fMaxIntervalMonths_o : REAL;
    fLambdaEff_o : REAL;
    bAnnualEnough_o : BOOL;
END_VAR
r := FC_DL_DiagProofTestIntervalCalc(fTargetPfd := 1.0, fLambdaDuPerH := 1.0, fProofCoverage := 1.0, iVotingCode := 1, fMaxIntervalH => fMaxIntervalH_o, fMaxIntervalMonths => fMaxIntervalMonths_o, fLambdaEff => fLambdaEff_o, bAnnualEnough => bAnnualEnough_o);
END_PROGRAM
