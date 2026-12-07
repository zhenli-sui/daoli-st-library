PROGRAM TC_FC_DL_CementSeparatorCutSizeCalc
VAR
    r : BOOL;
    fD50Um_o : REAL;
    fCircLoad_o : REAL;
    iFinenessClass_o : INT;
    bTooCoarse_o : BOOL;
    bTooFine_o : BOOL;
END_VAR
r := FC_DL_CementSeparatorCutSizeCalc(fAirFlowM3h := 1.0, fRotorRpm := 1.0, fKcFactor := 1.0, fFeedTph := 1.0, fFinesTph := 1.0, fD50Um => fD50Um_o, fCircLoad => fCircLoad_o, iFinenessClass => iFinenessClass_o, bTooCoarse => bTooCoarse_o, bTooFine => bTooFine_o);
END_PROGRAM
