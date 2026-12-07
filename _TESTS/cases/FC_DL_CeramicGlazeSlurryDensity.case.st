PROGRAM TC_FC_DL_CeramicGlazeSlurryDensity
VAR
    r : BOOL;
    rRho_o : REAL;
    rSolidVolPct_o : REAL;
    rGlazeGm2_o : REAL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_CeramicGlazeSlurryDensity(rBaume := 1.0, rRhoDry := 1.0, rThickUm := 1.0, rRho => rRho_o, rSolidVolPct => rSolidVolPct_o, rGlazeGm2 => rGlazeGm2_o, bValid => bValid_o);
END_PROGRAM
