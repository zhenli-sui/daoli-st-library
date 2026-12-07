PROGRAM TC_FC_DL_FlotationReagentDosageCalc
VAR
    r : BOOL;
    fReagentKgH_o : REAL;
    fSolutionLph_o : REAL;
    fPerMinMl_o : REAL;
    bOverCap_o : BOOL;
END_VAR
r := FC_DL_FlotationReagentDosageCalc(fDryFeedTph := 1.0, fDosageGt := 1.0, fSolutionPct := 1.0, fDensityKgL := 1.0, fPumpMaxLph := 1.0, fReagentKgH => fReagentKgH_o, fSolutionLph => fSolutionLph_o, fPerMinMl => fPerMinMl_o, bOverCap => bOverCap_o);
END_PROGRAM
