PROGRAM TC_FC_DL_SpectroPredUncertCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rUncertainty_o : REAL;
    rCi95Half_o : REAL;
    bInTol_o : BOOL;
    nReleaseFlag_o : INT;
    rContribEcvPct_o : REAL;
    rContribDistPct_o : REAL;
    rContribTempPct_o : REAL;
END_VAR
r := FC_DL_SpectroPredUncertCalc(1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, bValid_o, rUncertainty_o, rCi95Half_o, bInTol_o, nReleaseFlag_o, rContribEcvPct_o, rContribDistPct_o, rContribTempPct_o);
END_PROGRAM
