PROGRAM TC_FC_DL_PlasticPelletQuenchHeatBalance
VAR
    r : REAL;
    rNeedKw_o : REAL;
    rGotKw_o : REAL;
    bAdequate_o : BOOL;
END_VAR
r := FC_DL_PlasticPelletQuenchHeatBalance(rOutKgH := 1.0, rCpKjKgK := 1.0, rMeltC := 1.0, rWaterInC := 1.0, rWaterOutC := 1.0, rWaterM3H := 1.0, rNeedKw => rNeedKw_o, rGotKw => rGotKw_o, bAdequate => bAdequate_o);
END_PROGRAM
