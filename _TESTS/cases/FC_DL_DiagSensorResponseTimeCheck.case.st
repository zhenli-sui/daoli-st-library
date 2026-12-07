PROGRAM TC_FC_DL_DiagSensorResponseTimeCheck
VAR
    r : BOOL;
    rTauS_o : REAL;
    rT63S_o : REAL;
    rT90S_o : REAL;
    bIdentifiable_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DiagSensorResponseTimeCheck(rBefore := 1.0, rAfter := 1.0, rV1 := 1.0, rT1 := 1.0, rV2 := 1.0, rT2 := 1.0, rT90LimitS := 1.0, rTauS => rTauS_o, rT63S => rT63S_o, rT90S => rT90S_o, bIdentifiable => bIdentifiable_o, bOk => bOk_o);
END_PROGRAM
