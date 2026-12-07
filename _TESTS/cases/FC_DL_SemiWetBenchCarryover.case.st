PROGRAM TC_FC_DL_SemiWetBenchCarryover
VAR
    r : BOOL;
    fCarryL_o : REAL;
    fReplenL_o : REAL;
    fTurnoverPct_o : REAL;
    bOverTurnover_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiWetBenchCarryover(nWafers := 1, fVolPerWaferMl := 1.0, fBathVolL := 1.0, fReplenFactor := 1.0, fCarryL => fCarryL_o, fReplenL => fReplenL_o, fTurnoverPct => fTurnoverPct_o, bOverTurnover => bOverTurnover_o, bOk => bOk_o);
END_PROGRAM
