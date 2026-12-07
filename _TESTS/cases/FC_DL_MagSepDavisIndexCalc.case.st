PROGRAM TC_FC_DL_MagSepDavisIndexCalc
VAR
    r : BOOL;
    fMagYieldPct_o : REAL;
    fFeRecoveryPct_o : REAL;
    fNonMagFeShare_o : REAL;
    bLowRecovery_o : BOOL;
END_VAR
r := FC_DL_MagSepDavisIndexCalc(fMagMassG := 1.0, fTotalMassG := 1.0, fMagFePct := 1.0, fFeedFePct := 1.0, fMagYieldPct => fMagYieldPct_o, fFeRecoveryPct => fFeRecoveryPct_o, fNonMagFeShare => fNonMagFeShare_o, bLowRecovery => bLowRecovery_o);
END_PROGRAM
