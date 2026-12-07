PROGRAM TC_FC_DL_SimEncoderQuadratureGen
VAR
    r : BOOL;
    bPhaseA_o : BOOL;
    bPhaseB_o : BOOL;
    nCount_o : DINT;
    rResDeg_o : REAL;
    nEdgeIdx_o : INT;
END_VAR
r := FC_DL_SimEncoderQuadratureGen(rAngleDeg := 1.0, nPpr := 1, bReverse := TRUE, bPhaseA => bPhaseA_o, bPhaseB => bPhaseB_o, nCount => nCount_o, rResDeg => rResDeg_o, nEdgeIdx => nEdgeIdx_o);
END_PROGRAM
