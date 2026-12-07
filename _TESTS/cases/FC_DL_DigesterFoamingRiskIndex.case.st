PROGRAM TC_FC_DL_DigesterFoamingRiskIndex
VAR
    r : BOOL;
    fScore_o : REAL;
    nTier_o : INT;
    nMainCause_o : INT;
    fPartVfa_o : REAL;
    fPartFoam_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DigesterFoamingRiskIndex(fVfaAlk := 1.0, fFoamM := 1.0, fLoadVs := 1.0, fTempDrop := 1.0, fScore => fScore_o, nTier => nTier_o, nMainCause => nMainCause_o, fPartVfa => fPartVfa_o, fPartFoam => fPartFoam_o, bOk => bOk_o);
END_PROGRAM
