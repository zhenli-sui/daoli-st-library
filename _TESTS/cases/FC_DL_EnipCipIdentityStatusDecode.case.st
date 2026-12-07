PROGRAM TC_FC_DL_EnipCipIdentityStatusDecode
VAR
    r : BOOL;
    bOwned_o : BOOL;
    bConfigured_o : BOOL;
    bMinorRecoverable_o : BOOL;
    bMinorUnrecoverable_o : BOOL;
    bMajorRecoverable_o : BOOL;
    bMajorUnrecoverable_o : BOOL;
    bDataTrustworthy_o : BOOL;
    nFaultClass_o : INT;
END_VAR
r := FC_DL_EnipCipIdentityStatusDecode(wStatus := 16#01, bOwned => bOwned_o, bConfigured => bConfigured_o, bMinorRecoverable => bMinorRecoverable_o, bMinorUnrecoverable => bMinorUnrecoverable_o, bMajorRecoverable => bMajorRecoverable_o, bMajorUnrecoverable => bMajorUnrecoverable_o, bDataTrustworthy => bDataTrustworthy_o, nFaultClass => nFaultClass_o);
END_PROGRAM
