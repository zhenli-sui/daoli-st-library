PROGRAM TC_FC_DL_PharmaAsepticLaminarAirflowCheck
VAR
    r : BOOL;
    rVelocityMs_o : REAL;
    rAch_o : REAL;
    bVelocityOk_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticLaminarAirflowCheck(rSupplyM3h := 1.0, rGrilleAreaM2 := 1.0, rRoomVolumeM3 := 1.0, rTargetMs := 1.0, rTolPct := 1.0, rVelocityMs => rVelocityMs_o, rAch => rAch_o, bVelocityOk => bVelocityOk_o, bBad => bBad_o);
END_PROGRAM
