PROGRAM TC_FC_DL_MaintDeferralRiskCalc
VAR
    r : REAL;
    rDailyCost_o : REAL;
    rRiskIndex_o : REAL;
    nMaxDeferDays_o : INT;
    nAction_o : INT;
    bOverdue_o : BOOL;
END_VAR
r := FC_DL_MaintDeferralRiskCalc(nDaysDeferred := 1, rDegradePerDayPct := 1.0, nConsequence := 1, rDetectFactor := 1.0, rDailyCost => rDailyCost_o, rRiskIndex => rRiskIndex_o, nMaxDeferDays => nMaxDeferDays_o, nAction => nAction_o, bOverdue => bOverdue_o);
END_PROGRAM
