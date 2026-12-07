PROGRAM TC_FC_DL_CeramicBallMillGrindEnergy
VAR
    r : BOOL;
    rSpecKwhT_o : REAL;
    rOverKwhT_o : REAL;
    bOverTarget_o : BOOL;
    rNetKw_o : REAL;
END_VAR
r := FC_DL_CeramicBallMillGrindEnergy(rMotorKw := 1.0, rLoadFactor := 1.0, rIdleKw := 1.0, rThroughputTph := 1.0, rTargetKwhT := 1.0, rSpecKwhT => rSpecKwhT_o, rOverKwhT => rOverKwhT_o, bOverTarget => bOverTarget_o, rNetKw => rNetKw_o);
END_PROGRAM
