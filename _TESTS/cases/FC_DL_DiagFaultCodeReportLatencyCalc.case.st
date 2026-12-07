PROGRAM TC_FC_DL_DiagFaultCodeReportLatencyCalc
VAR
    r : INT;
    rAvgMs_o : REAL;
    rMaxMs_o : REAL;
    nOverCount_o : INT;
    nValidCount_o : INT;
    bLinkSuspect_o : BOOL;
    nLevel_o : INT;
END_VAR
r := FC_DL_DiagFaultCodeReportLatencyCalc(aDetectTsMs := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], aReportTsMs := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], rBudgetMs := 1.0, rAvgMs => rAvgMs_o, rMaxMs => rMaxMs_o, nOverCount => nOverCount_o, nValidCount => nValidCount_o, bLinkSuspect => bLinkSuspect_o, nLevel => nLevel_o);
END_PROGRAM
