PROGRAM TC_FC_DL_PackCaseCountReconcile
VAR
    r : BOOL;
    nExpect_o : INT;
    nDiff_o : INT;
    bMatch_o : BOOL;
    bTailOk_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PackCaseCountReconcile(nBottleCnt := 1, nPerCase := 1, nCaseCnt := 1, nPerPallet := 1, nPalletCnt := 1, nExpect => nExpect_o, nDiff => nDiff_o, bMatch => bMatch_o, bTailOk => bTailOk_o, bOk => bOk_o);
END_PROGRAM
