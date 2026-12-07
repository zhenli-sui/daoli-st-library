PROGRAM TC_FC_DL_PlasShrinkCompensationCalc
VAR
    r : BOOL;
    rMoldMm_o : REAL;
    rDevMm_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasShrinkCompensationCalc(rPartMm := 1.0, rShrink := 1.0, rShrinkAct := 1.0, rTolMm := 1.0, rMoldMm => rMoldMm_o, rDevMm => rDevMm_o, iTier => iTier_o);
END_PROGRAM
