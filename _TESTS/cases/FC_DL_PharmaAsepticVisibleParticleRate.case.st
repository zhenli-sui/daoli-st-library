PROGRAM TC_FC_DL_PharmaAsepticVisibleParticleRate
VAR
    r : BOOL;
    rRejectPct_o : REAL;
    rDetectP_o : REAL;
    rMissProb_o : REAL;
    bRateOk_o : BOOL;
    bMissOk_o : BOOL;
    bSampleWarn_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticVisibleParticleRate(nInspected := 1, nRejected := 1, nPasses := 1, rRejectMinPct := 1.0, rRejectMaxPct := 1.0, rMaxMissProb := 1.0, rRejectPct => rRejectPct_o, rDetectP => rDetectP_o, rMissProb => rMissProb_o, bRateOk => bRateOk_o, bMissOk => bMissOk_o, bSampleWarn => bSampleWarn_o, bBad => bBad_o);
END_PROGRAM
