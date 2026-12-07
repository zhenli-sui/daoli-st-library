PROGRAM TC_FC_DL_DewaterFiltrateSolidLoss
VAR
    r : BOOL;
    fFeedDs_o : REAL;
    fCakeDs_o : REAL;
    fLossDs_o : REAL;
    fRecovery_o : REAL;
    fCakeQCalc_o : REAL;
    bHiddenLoss_o : BOOL;
    nTier_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DewaterFiltrateSolidLoss(fFeedQ := 1.0, fFeedTs := 1.0, fCakeTs := 1.0, fFilSs := 1.0, fCakeQ := 1.0, fFeedDs => fFeedDs_o, fCakeDs => fCakeDs_o, fLossDs => fLossDs_o, fRecovery => fRecovery_o, fCakeQCalc => fCakeQCalc_o, bHiddenLoss => bHiddenLoss_o, nTier => nTier_o, bOk => bOk_o);
END_PROGRAM
