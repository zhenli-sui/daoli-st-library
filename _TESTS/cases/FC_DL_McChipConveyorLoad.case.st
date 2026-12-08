PROGRAM TC_FC_DL_McChipConveyorLoad
VAR
    rMrrCm3Min : REAL;
    rDensity : REAL;
    rRatedKgMin : REAL;
    rCarryOver : REAL;
    rBinCapKg : REAL;
    rBinUsedKg : REAL;
    rLoadPct_o : REAL;
    rFullInMin_o : REAL;
    bOverload_o : BOOL;
END_VAR
FC_DL_McChipConveyorLoad(rMrrCm3Min := 320.0, rDensity := 7.85, rRatedKgMin := 12.0, rCarryOver := 1.6, rBinCapKg := 200.0, rBinUsedKg := 80.0, rLoadPct => rLoadPct_o, rFullInMin => rFullInMin_o, bOverload => bOverload_o);
END_PROGRAM
