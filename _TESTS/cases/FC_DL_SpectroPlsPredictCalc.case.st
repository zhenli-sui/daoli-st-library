PROGRAM TC_FC_DL_SpectroPlsPredictCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rScore1_o : REAL;
    rPredY_o : REAL;
    rResidual_o : REAL;
    rQResidual_o : REAL;
    bModelMismatch_o : BOOL;
END_VAR
r := FC_DL_SpectroPlsPredictCalc(0, 0, 0, 0, 1.0, 1.0, 1, 1, bValid_o, rScore1_o, rPredY_o, rResidual_o, rQResidual_o, bModelMismatch_o);
END_PROGRAM
