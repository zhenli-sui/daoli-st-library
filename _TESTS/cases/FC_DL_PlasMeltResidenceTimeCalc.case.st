PROGRAM TC_FC_DL_PlasMeltResidenceTimeCalc
VAR
    r : BOOL;
    rShots_o : REAL;
    rTresMin_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasMeltResidenceTimeCalc(rBarrelCm3 := 1.0, rShotCm3 := 1.0, rCycleS := 1.0, rLimitMin := 1.0, rShots => rShots_o, rTresMin => rTresMin_o, iTier => iTier_o);
END_PROGRAM
