PROGRAM TC_FC_DL_DistZeroSeqDirectionalCalc
VAR
    r : REAL;
    rI0A_o : REAL;
    rAngDeg_o : REAL;
    bCandidate_o : BOOL;
    nConfidence_o : INT;
END_VAR
r := FC_DL_DistZeroSeqDirectionalCalc(rIaA := 1.0, rIaDeg := 1.0, rIbA := 1.0, rIbDeg := 1.0, rIcA := 1.0, rIcDeg := 1.0, rU0V := 1.0, rU0Deg := 1.0, rI0ThrA := 1.0, rAngThrDeg := 1.0, rI0A => rI0A_o, rAngDeg => rAngDeg_o, bCandidate => bCandidate_o, nConfidence => nConfidence_o);
END_PROGRAM
