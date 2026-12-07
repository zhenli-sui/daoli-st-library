PROGRAM TC_FC_DL_AgriIrrigationEtDemand
VAR
    r : BOOL;
    fEtcMm_o : REAL;
    fVolGrossM3_o : REAL;
    fPerPlantL_o : REAL;
    fHours_o : REAL;
    bOverCapacity_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriIrrigationEtDemand(fEt0 := 1.0, fKc := 1.0, fAreaHa := 1.0, fEffPct := 1.0, fDripperLh := 1.0, nPlants := 1, fEtcMm => fEtcMm_o, fVolGrossM3 => fVolGrossM3_o, fPerPlantL => fPerPlantL_o, fHours => fHours_o, bOverCapacity => bOverCapacity_o, bOk => bOk_o);
END_PROGRAM
