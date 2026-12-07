PROGRAM TC_FC_DL_PvStringMismatchLoss
VAR
    r : BOOL;
    fLossPct_o : REAL;
    fSpreadPct_o : REAL;
    bOverSpread_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PvStringMismatchLoss(nStr := 1, aIsc := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fSpreadLim := 1.0, fLossPct => fLossPct_o, fSpreadPct => fSpreadPct_o, bOverSpread => bOverSpread_o, bOk => bOk_o);
END_PROGRAM
