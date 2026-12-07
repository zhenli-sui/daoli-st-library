PROGRAM TC_FC_DL_AgriGrainDryingLoad
VAR
    r : BOOL;
    fWaterKg_o : REAL;
    fMassOutKg_o : REAL;
    fEnergyKwh_o : REAL;
    fHours_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriGrainDryingLoad(fMassInKg := 1.0, fMiPct := 1.0, fMfPct := 1.0, fSpecKwhPerKg := 1.0, fBurnerKw := 1.0, fWaterKg => fWaterKg_o, fMassOutKg => fMassOutKg_o, fEnergyKwh => fEnergyKwh_o, fHours => fHours_o, bOk => bOk_o);
END_PROGRAM
