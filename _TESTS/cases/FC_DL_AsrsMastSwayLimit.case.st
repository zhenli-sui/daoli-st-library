PROGRAM TC_FC_DL_AsrsMastSwayLimit
VAR
    rMastH : REAL;
    rAccel : REAL;
    rLoadKg : REAL;
    rSectionK : REAL;
    rForkGap : REAL;
    rSwayMm_o : REAL;
    rDerate_o : REAL;
    bLimitHit_o : BOOL;
END_VAR
FC_DL_AsrsMastSwayLimit(rMastH := 18.0, rAccel := 0.6, rLoadKg := 1000.0, rSectionK := 0.08, rForkGap := 60.0, rSwayMm => rSwayMm_o, rDerate => rDerate_o, bLimitHit => bLimitHit_o);
END_PROGRAM
