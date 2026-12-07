PROGRAM TC_FC_DL_DigesterGasHolderBalance
VAR
    r : BOOL;
    fNet_o : REAL;
    fTimeToFull_o : REAL;
    fTimeToEmpty_o : REAL;
    bFlareNow_o : BOOL;
    bVacuumRisk_o : BOOL;
    nTier_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DigesterGasHolderBalance(fProd := 1.0, fUse := 1.0, fHolder := 1.0, fCapMax := 1.0, fCapMin := 1.0, fNet => fNet_o, fTimeToFull => fTimeToFull_o, fTimeToEmpty => fTimeToEmpty_o, bFlareNow => bFlareNow_o, bVacuumRisk => bVacuumRisk_o, nTier => nTier_o, bOk => bOk_o);
END_PROGRAM
