PROGRAM TC_FC_DL_PvRowPitchShading
VAR
    r : BOOL;
    fPitchReq_o : REAL;
    fSlack_o : REAL;
    bShadowFree_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PvRowPitchShading(fH := 1.0, fAltDeg := 1.0, fAziDeg := 1.0, fRowAziDeg := 1.0, fPitchActual := 1.0, fPitchReq => fPitchReq_o, fSlack => fSlack_o, bShadowFree => bShadowFree_o, bOk => bOk_o);
END_PROGRAM
