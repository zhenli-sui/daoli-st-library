PROGRAM TC_FC_DL_McAirSupplyBalance
VAR
    nMachines : INT;
    rNlPerMin : REAL;
    rSimul : REAL;
    rLeakPct : REAL;
    rSupplyNl : REAL;
    rTankL : REAL;
    rWorkBar : REAL;
    rMinBar : REAL;
    rDemandNl_o : REAL;
    rMarginPct_o : REAL;
    rBufferSec_o : REAL;
END_VAR
FC_DL_McAirSupplyBalance(nMachines := 8, rNlPerMin := 180.0, rSimul := 0.6, rLeakPct := 20.0, rSupplyNl := 1200.0, rTankL := 1000.0, rWorkBar := 7.0, rMinBar := 5.0, rDemandNl => rDemandNl_o, rMarginPct => rMarginPct_o, rBufferSec => rBufferSec_o);
END_PROGRAM
