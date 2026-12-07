PROGRAM TC_FC_DL_PharmaAsepticTunnelFhCalc
VAR
    r : BOOL;
    rFhOut_o : REAL;
    rRate_o : REAL;
    bReached_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticTunnelFhCalc(rTempC := 1.0, rDtMin := 1.0, rFhIn := 1.0, rFhTarget := 1.0, rFhOut => rFhOut_o, rRate => rRate_o, bReached => bReached_o, bBad => bBad_o);
END_PROGRAM
