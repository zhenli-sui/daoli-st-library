PROGRAM TC_FC_DL_PlasticExtrudMeltTempWindow
VAR
    r : BOOL;
    rAccOut_o : REAL;
    rOverC_o : REAL;
    bOverHi_o : BOOL;
    bOverLo_o : BOOL;
END_VAR
r := FC_DL_PlasticExtrudMeltTempWindow(rMeltC := 1.0, rLoC := 1.0, rHiC := 1.0, rDtS := 1.0, rOverMinAcc := 1.0, rOverLimit := 1.0, rAccOut => rAccOut_o, rOverC => rOverC_o, bOverHi => bOverHi_o, bOverLo => bOverLo_o);
END_PROGRAM
