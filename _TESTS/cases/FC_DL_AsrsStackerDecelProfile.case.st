PROGRAM TC_FC_DL_AsrsStackerDecelProfile
VAR
    rVel : REAL;
    rDistToGo : REAL;
    rDecel : REAL;
    rCreepVel : REAL;
    rCreepTime : REAL;
    rBrakeDist_o : REAL;
    rMargin_o : REAL;
    bMustCreep_o : BOOL;
    rEtaSec_o : REAL;
END_VAR
FC_DL_AsrsStackerDecelProfile(rVel := 2.0, rDistToGo := 3.2, rDecel := 1.2, rCreepVel := 0.1, rCreepTime := 0.5, rBrakeDist => rBrakeDist_o, rMargin => rMargin_o, bMustCreep => bMustCreep_o, rEtaSec => rEtaSec_o);
END_PROGRAM
