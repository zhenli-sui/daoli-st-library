PROGRAM TC_FC_DL_RareEarthSepFactorCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rSepFactor_o : REAL;
    rRequiredStages_o : REAL;
    bStageShortage_o : BOOL;
    rPurityEst_o : REAL;
END_VAR
r := FC_DL_RareEarthSepFactorCalc(rD1 := 1.0, rD2 := 1.0, rDmin := 1.0, nStageCount := 1, rPurityTarget := 1.0, bValid => bValid_o, rSepFactor => rSepFactor_o, rRequiredStages => rRequiredStages_o, bStageShortage => bStageShortage_o, rPurityEst => rPurityEst_o);
END_PROGRAM
