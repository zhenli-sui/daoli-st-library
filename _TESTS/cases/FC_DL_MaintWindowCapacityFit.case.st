PROGRAM TC_FC_DL_MaintWindowCapacityFit
VAR
    r : BOOL;
    fAvailHours_o : REAL;
    nExpected_o : INT;
    nConservative_o : INT;
    fUtilizationPct_o : REAL;
    bOverload_o : BOOL;
END_VAR
r := FC_DL_MaintWindowCapacityFit(fWindowH := 1.0, fMeanJobH := 1.0, fStdJobH := 1.0, nCrews := 1, fSetupH := 1.0, fAvailHours => fAvailHours_o, nExpected => nExpected_o, nConservative => nConservative_o, fUtilizationPct => fUtilizationPct_o, bOverload => bOverload_o);
END_PROGRAM
