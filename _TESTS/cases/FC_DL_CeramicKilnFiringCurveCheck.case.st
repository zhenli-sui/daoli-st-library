PROGRAM TC_FC_DL_CeramicKilnFiringCurveCheck
VAR
    r : BOOL;
    bRateOk_o : BOOL;
    bSoakOk_o : BOOL;
    bPass_o : BOOL;
    rRateDev_o : REAL;
END_VAR
r := FC_DL_CeramicKilnFiringCurveCheck(rRateNow := 1.0, rRateMin := 1.0, rRateMax := 1.0, rSoakMin := 1.0, rSoakReq := 1.0, bRateOk => bRateOk_o, bSoakOk => bSoakOk_o, bPass => bPass_o, rRateDev => rRateDev_o);
END_PROGRAM
