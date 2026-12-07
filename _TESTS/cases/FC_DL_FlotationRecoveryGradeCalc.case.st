PROGRAM TC_FC_DL_FlotationRecoveryGradeCalc
VAR
    r : BOOL;
    fRecoveryPct_o : REAL;
    fTailingGradePct_o : REAL;
    fEnrichRatio_o : REAL;
    bMassBalanceBad_o : BOOL;
    bRecoveryHigh_o : BOOL;
END_VAR
r := FC_DL_FlotationRecoveryGradeCalc(fFeedTph := 1.0, fFeedGradePct := 1.0, fConcTph := 1.0, fConcGradePct := 1.0, fRecoveryPct => fRecoveryPct_o, fTailingGradePct => fTailingGradePct_o, fEnrichRatio => fEnrichRatio_o, bMassBalanceBad => bMassBalanceBad_o, bRecoveryHigh => bRecoveryHigh_o);
END_PROGRAM
