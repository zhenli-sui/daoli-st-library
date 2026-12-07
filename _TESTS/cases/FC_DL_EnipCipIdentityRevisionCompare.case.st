PROGRAM TC_FC_DL_EnipCipIdentityRevisionCompare
VAR
    r : BOOL;
    bCompatible_o : BOOL;
    bNewer_o : BOOL;
    bOlder_o : BOOL;
    bMajorDiff_o : BOOL;
    nDevMajor_o : INT;
    nDevMinor_o : INT;
    nNeedMajor_o : INT;
    nNeedMinor_o : INT;
END_VAR
r := FC_DL_EnipCipIdentityRevisionCompare(wDevRev := 16#01, wNeedRev := 16#01, bCompatible => bCompatible_o, bNewer => bNewer_o, bOlder => bOlder_o, bMajorDiff => bMajorDiff_o, nDevMajor => nDevMajor_o, nDevMinor => nDevMinor_o, nNeedMajor => nNeedMajor_o, nNeedMinor => nNeedMinor_o);
END_PROGRAM
