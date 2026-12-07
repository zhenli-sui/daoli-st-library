PROGRAM TC_FC_DL_AlarmBypassScopeAudit
VAR
    r : BOOL;
    nUnsafe_o : INT;
    nFirstIdx_o : INT;
    bUnsafe_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmBypassScopeAudit(nCnt := 1, aAreaMask := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], wSafetyMask := 16#01, nUnsafe => nUnsafe_o, nFirstIdx => nFirstIdx_o, bUnsafe => bUnsafe_o, bOk => bOk_o);
END_PROGRAM
