PROGRAM TC_FC_DL_PelletMillDurabilityCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rPdiPct_o : REAL;
    rFinesPct_o : REAL;
    nQualityGrade_o : INT;
    rMoistureDev_o : REAL;
    bMoistureHighRisk_o : BOOL;
END_VAR
r := FC_DL_PelletMillDurabilityCalc(rWeightBefore := 1.0, rWeightAfter := 1.0, rMoisture := 1.0, rStarchGelPct := 1.0, rTempOut := 1.0, rWeightBeforeMin := 1.0, bValid => bValid_o, rPdiPct => rPdiPct_o, rFinesPct => rFinesPct_o, nQualityGrade => nQualityGrade_o, rMoistureDev => rMoistureDev_o, bMoistureHighRisk => bMoistureHighRisk_o);
END_PROGRAM
