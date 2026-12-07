PROGRAM TC_FC_DL_DiagSparePartLifeIndex
VAR
    r : BOOL;
    fLifePct_o : REAL;
    nDriver_o : INT;
    bReplace_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DiagSparePartLifeIndex(fRunH := 1.0, fRatedH := 1.0, nCycles := 1, nRatedCycles := 1, fTempAvg := 1.0, fTempRef := 1.0, fLifePct => fLifePct_o, nDriver => nDriver_o, bReplace => bReplace_o, bOk => bOk_o);
END_PROGRAM
