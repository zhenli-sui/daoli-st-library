PROGRAM TC_FC_DL_FlotationFrothRemovalCalc
VAR
    r : BOOL;
    fFrothMassKg_o : REAL;
    fRefreshMin_o : REAL;
    bStarved_o : BOOL;
    bFlooded_o : BOOL;
END_VAR
r := FC_DL_FlotationFrothRemovalCalc(fFrothDepthMm := 1.0, fCellAreaM2 := 1.0, fFrothDensityKgL := 1.0, fFrothOutKgH := 1.0, fFrothMassKg => fFrothMassKg_o, fRefreshMin => fRefreshMin_o, bStarved => bStarved_o, bFlooded => bFlooded_o);
END_PROGRAM
