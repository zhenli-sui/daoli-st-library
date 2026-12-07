PROGRAM TC_FC_DL_UvTransmittanceDoseCalc
VAR
    r : BOOL;
    fDoseEff_o : REAL;
    fUvtFactor_o : REAL;
    fPowerRatio_o : REAL;
    fMargin_o : REAL;
    nTier_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_UvTransmittanceDoseCalc(fDoseNom := 1.0, fUvt := 1.0, fUvtRef := 1.0, fDoseNeed := 1.0, fFlowRatio := 1.0, fDoseEff => fDoseEff_o, fUvtFactor => fUvtFactor_o, fPowerRatio => fPowerRatio_o, fMargin => fMargin_o, nTier => nTier_o, bOk => bOk_o);
END_PROGRAM
