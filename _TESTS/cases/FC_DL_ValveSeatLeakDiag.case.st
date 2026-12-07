PROGRAM TC_FC_DL_ValveSeatLeakDiag
VAR
    r : BOOL;
    rLeakMlMin_o : REAL;
    bLeak_o : BOOL;
    rRatio_o : REAL;
    bDataValid_o : BOOL;
END_VAR
r := FC_DL_ValveSeatLeakDiag(rVolL := 1.0, rDropBarMin := 1.0, rPabsBar := 1.0, rLimitMlMin := 1.0, rLeakMlMin => rLeakMlMin_o, bLeak => bLeak_o, rRatio => rRatio_o, bDataValid => bDataValid_o);
END_PROGRAM
