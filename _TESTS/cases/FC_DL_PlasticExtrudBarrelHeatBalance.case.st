PROGRAM TC_FC_DL_PlasticExtrudBarrelHeatBalance
VAR
    r : REAL;
    rNeedKw_o : REAL;
    rLoadPct_o : REAL;
    rReachS_o : REAL;
    bHeaterSat_o : BOOL;
END_VAR
r := FC_DL_PlasticExtrudBarrelHeatBalance(rMassFlowKgH := 1.0, rCpKjKgK := 1.0, rMeltDeltaK := 1.0, rBarrelMassKg := 1.0, rBarrelLossW := 1.0, rShearHeatW := 1.0, rHeaterKw := 1.0, rHeatupS := 1.0, rTempGapK := 1.0, rNeedKw => rNeedKw_o, rLoadPct => rLoadPct_o, rReachS => rReachS_o, bHeaterSat => bHeaterSat_o);
END_PROGRAM
