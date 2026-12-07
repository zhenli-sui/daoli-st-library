PROGRAM TC_FC_DL_MaintPmComplianceCalc
VAR
    r : REAL;
    rCompliancePct_o : REAL;
    rGapPct_o : REAL;
    nDueCount_o : INT;
    nVerdict_o : INT;
    bMissedAlert_o : BOOL;
END_VAR
r := FC_DL_MaintPmComplianceCalc(nOnTime := 1, nOverdue := 1, nMissed := 1, nPlanned := 1, rCompliancePct => rCompliancePct_o, rGapPct => rGapPct_o, nDueCount => nDueCount_o, nVerdict => nVerdict_o, bMissedAlert => bMissedAlert_o);
END_PROGRAM
