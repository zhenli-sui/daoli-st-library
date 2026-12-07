PROGRAM TC_FC_DL_PackPalletTierLimit
VAR
    r : BOOL;
    nTierMax_o : INT;
    fStackH_o : REAL;
    bOver_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PackPalletTierLimit(fMaxHeightM := 1.0, fPalletH := 1.0, fTierH := 1.0, fClearM := 1.0, nTierPlan := 1, nTierMax => nTierMax_o, fStackH => fStackH_o, bOver => bOver_o, bOk => bOk_o);
END_PROGRAM
