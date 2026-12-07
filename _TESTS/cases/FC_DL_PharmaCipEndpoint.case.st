PROGRAM TC_FC_DL_PharmaCipEndpoint
VAR
    r : BOOL;
    rRatio_o : REAL;
    bCondOk_o : BOOL;
    bTempOk_o : BOOL;
    bHoldOk_o : BOOL;
    bRinseDone_o : BOOL;
    nReason_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaCipEndpoint(rCond := 1.0, rCondBase := 1.0, rRatioLimit := 1.0, rTemp := 1.0, rTempMin := 1.0, rHoldMin := 1.0, rElapsedMin := 1.0, rRatio => rRatio_o, bCondOk => bCondOk_o, bTempOk => bTempOk_o, bHoldOk => bHoldOk_o, bRinseDone => bRinseDone_o, nReason => nReason_o, bValid => bValid_o);
END_PROGRAM
