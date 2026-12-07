PROGRAM TC_FC_DL_SpectroSgSmoothCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    arSmoothed_o : T_DL_SpecVec256;
    arDeriv1_o : T_DL_SpecVec256;
    rNoise_o : REAL;
    bWindowInvalid_o : BOOL;
END_VAR
r := FC_DL_SpectroSgSmoothCalc(0, 1, 1, 1, 1.0, bValid_o, arSmoothed_o, arDeriv1_o, rNoise_o, bWindowInvalid_o);
END_PROGRAM
