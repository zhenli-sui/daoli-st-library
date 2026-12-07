PROGRAM TC_FC_DL_TexFabricGsmCalc
VAR
    r : BOOL;
    fGsm_o : REAL;
    fWarpSharePct_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_TexFabricGsmCalc(nWarpPer10cm := 1, nWeftPer10cm := 1, fTexWarp := 1.0, fTexWeft := 1.0, fCrimpPct := 1.0, fGsm => fGsm_o, fWarpSharePct => fWarpSharePct_o, bOk => bOk_o);
END_PROGRAM
