PROGRAM TC_FC_DL_SemiImplantDoseCheck
VAR
    r : BOOL;
    fDose_o : REAL;
    fDevPct_o : REAL;
    bInSpec_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiImplantDoseCheck(fBeamA := 1.0, fTimeS := 1.0, fAreaCm2 := 1.0, nCharge := 1, fTargetDose := 1.0, fDose => fDose_o, fDevPct => fDevPct_o, bInSpec => bInSpec_o, bOk => bOk_o);
END_PROGRAM
