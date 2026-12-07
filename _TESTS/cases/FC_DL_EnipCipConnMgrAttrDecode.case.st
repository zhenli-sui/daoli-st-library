PROGRAM TC_FC_DL_EnipCipConnMgrAttrDecode
VAR
    r : BOOL;
    rUsage_o : REAL;
    rRejectPct_o : REAL;
    bNearFull_o : BOOL;
    bParamSuspect_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_EnipCipConnMgrAttrDecode(nOpen := 1, nAll := 1, nReject := 1, nMaxConn := 1, rUsage => rUsage_o, rRejectPct => rRejectPct_o, bNearFull => bNearFull_o, bParamSuspect => bParamSuspect_o, bValid => bValid_o);
END_PROGRAM
