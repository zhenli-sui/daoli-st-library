PROGRAM TC_FC_DL_PortAgvOpportunityCharge
VAR
    r : BOOL;
    rChargeMin_o : REAL;
    rDeficitKwh_o : REAL;
END_VAR
r := FC_DL_PortAgvOpportunityCharge(rSocPct := 1.0, rSocSafePct := 1.0, rSocTargetPct := 1.0, rIdleMin := 1.0, rChargeKw := 1.0, rCapKwh := 1.0, rChargeEff := 1.0, rChargeMin => rChargeMin_o, rDeficitKwh => rDeficitKwh_o);
END_PROGRAM
