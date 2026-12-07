PROGRAM TC_FC_DL_TailingCriticalVelocityCalc
VAR
    r : BOOL;
    fCritVelMs_o : REAL;
    fActVelMs_o : REAL;
    fVelMarginPct_o : REAL;
    bDepositRisk_o : BOOL;
END_VAR
r := FC_DL_TailingCriticalVelocityCalc(fPipeDiaM := 1.0, fSolidSg := 1.0, fFlCoeff := 1.0, fSlurryFlowM3h := 1.0, fCritVelMs => fCritVelMs_o, fActVelMs => fActVelMs_o, fVelMarginPct => fVelMarginPct_o, bDepositRisk => bDepositRisk_o);
END_PROGRAM
