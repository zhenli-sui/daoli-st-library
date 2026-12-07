PROGRAM TC_FC_DL_SpectroMscCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    arMsc_o : T_DL_SpecVec256;
    rSlopeA_o : REAL;
    rOffsetB_o : REAL;
    bSlopeDev_o : BOOL;
END_VAR
r := FC_DL_SpectroMscCalc(0, 0, 1, 1.0, bValid_o, arMsc_o, rSlopeA_o, rOffsetB_o, bSlopeDev_o);
END_PROGRAM
