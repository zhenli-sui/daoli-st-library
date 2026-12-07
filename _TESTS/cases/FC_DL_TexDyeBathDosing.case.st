PROGRAM TC_FC_DL_TexDyeBathDosing
VAR
    r : BOOL;
    fBathL_o : REAL;
    fChemKg_o : REAL;
    fStockL_o : REAL;
    fWaterL_o : REAL;
    bTooConcentrated_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_TexDyeBathDosing(fFabricKg := 1.0, fLr := 1.0, fChemGperL := 1.0, fStockPct := 1.0, fStockDensity := 1.0, fBathL => fBathL_o, fChemKg => fChemKg_o, fStockL => fStockL_o, fWaterL => fWaterL_o, bTooConcentrated => bTooConcentrated_o, bOk => bOk_o);
END_PROGRAM
