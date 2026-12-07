PROGRAM TC_FC_DL_DiagSafeDcCoverageCalc
VAR
    r : BOOL;
    fDcDangerousPct_o : REAL;
    fDcSafePct_o : REAL;
    fSpuriousPerYear_o : REAL;
    bDcLow_o : BOOL;
    bSpuriousHigh_o : BOOL;
END_VAR
r := FC_DL_DiagSafeDcCoverageCalc(fLambdaDd := 1.0, fLambdaDu := 1.0, fLambdaSd := 1.0, fLambdaSu := 1.0, fDcDangerousPct => fDcDangerousPct_o, fDcSafePct => fDcSafePct_o, fSpuriousPerYear => fSpuriousPerYear_o, bDcLow => bDcLow_o, bSpuriousHigh => bSpuriousHigh_o);
END_PROGRAM
