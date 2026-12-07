PROGRAM TC_FC_DL_AgriGreenhouseVentRate
VAR
    r : BOOL;
    fAch_o : REAL;
    fFlowM3h_o : REAL;
    fSensibleKw_o : REAL;
    bExcess_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriGreenhouseVentRate(nFans := 1, fFanM3h := 1.0, fHouseVolM3 := 1.0, fDeltaTK := 1.0, fAch => fAch_o, fFlowM3h => fFlowM3h_o, fSensibleKw => fSensibleKw_o, bExcess => bExcess_o, bOk => bOk_o);
END_PROGRAM
