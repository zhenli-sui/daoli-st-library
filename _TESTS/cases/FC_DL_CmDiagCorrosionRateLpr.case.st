PROGRAM TC_FC_DL_CmDiagCorrosionRateLpr
VAR
    r : BOOL;
    rIcorrUa_o : REAL;
    rCr_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagCorrosionRateLpr(rRp := 1.0, rBetaMv := 1.0, rEw := 1.0, rRho := 1.0, rIcorrUa => rIcorrUa_o, rCr => rCr_o, iTier => iTier_o);
END_PROGRAM
