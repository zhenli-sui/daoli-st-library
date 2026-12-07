PROGRAM TC_FC_DL_SpectroSnvCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    arSnv_o : T_DL_SpecVec256;
    rMean_o : REAL;
    rStd_o : REAL;
    bFlatSpectrum_o : BOOL;
END_VAR
r := FC_DL_SpectroSnvCalc(0, 1, 1.0, bValid_o, arSnv_o, rMean_o, rStd_o, bFlatSpectrum_o);
END_PROGRAM
