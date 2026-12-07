PROGRAM TC_FC_DL_TexLoomEfficiency
VAR
    r : BOOL;
    fTheorPicks_o : REAL;
    fEffPct_o : REAL;
    fStopRatePct_o : REAL;
    bLowEff_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_TexLoomEfficiency(nPicksActual := 1, fRpm := 1.0, fRunMin := 1.0, fStopMin := 1.0, fTheorPicks => fTheorPicks_o, fEffPct => fEffPct_o, fStopRatePct => fStopRatePct_o, bLowEff => bLowEff_o, bOk => bOk_o);
END_PROGRAM
