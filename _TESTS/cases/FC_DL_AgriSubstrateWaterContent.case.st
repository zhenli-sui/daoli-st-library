PROGRAM TC_FC_DL_AgriSubstrateWaterContent
VAR
    r : BOOL;
    fThetaVpct_o : REAL;
    fRawPct_o : REAL;
    fDeficitL_o : REAL;
    bIrrigate_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriSubstrateWaterContent(fMassWetKg := 1.0, fMassDryKg := 1.0, fVolL := 1.0, fThetaFcPct := 1.0, fThetaWpPct := 1.0, fThetaVpct => fThetaVpct_o, fRawPct => fRawPct_o, fDeficitL => fDeficitL_o, bIrrigate => bIrrigate_o, bOk => bOk_o);
END_PROGRAM
