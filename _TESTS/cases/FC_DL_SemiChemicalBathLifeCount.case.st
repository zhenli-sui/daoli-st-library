PROGRAM TC_FC_DL_SemiChemicalBathLifeCount
VAR
    r : BOOL;
    fLifePct_o : REAL;
    nDriver_o : INT;
    bChange_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiChemicalBathLifeCount(nWaferAccum := 1, nLimit := 1, fConcPct := 1.0, fLifePct => fLifePct_o, nDriver => nDriver_o, bChange => bChange_o, bOk => bOk_o);
END_PROGRAM
