PROGRAM TC_FC_DL_PortQuayCraneGantrySkew
VAR
    r : REAL;
    bOver_o : BOOL;
    rDeg_o : REAL;
END_VAR
r := FC_DL_PortQuayCraneGantrySkew(rOdoSeaM := 1.0, rOdoLandM := 1.0, rRailGaugeM := 1.0, rSkewMaxM := 1.0, rTravMps := 1.0, bOver => bOver_o, rDeg => rDeg_o);
END_PROGRAM
