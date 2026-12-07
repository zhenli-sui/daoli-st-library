PROGRAM TC_FC_DL_SerialAdcPairUnpack
VAR
    r : BOOL;
    nV0_o : INT;
    nV1_o : INT;
    fPct0_o : REAL;
    fPct1_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SerialAdcPairUnpack(nB0 := 1, nB1 := 1, nB2 := 1, nV0 => nV0_o, nV1 => nV1_o, fPct0 => fPct0_o, fPct1 => fPct1_o, bOk => bOk_o);
END_PROGRAM
