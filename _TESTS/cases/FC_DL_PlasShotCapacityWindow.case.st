PROGRAM TC_FC_DL_PlasShotCapacityWindow
VAR
    r : BOOL;
    rUtil_o : REAL;
    rSlotG_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasShotCapacityWindow(rShotG := 1.0, rMaxShotG := 1.0, rUtil => rUtil_o, rSlotG => rSlotG_o, iTier => iTier_o);
END_PROGRAM
