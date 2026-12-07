PROGRAM TC_FC_DL_McFrameSubheaderCheck
VAR
    r : BOOL;
    bIs3E_o : BOOL;
    bToCpu_o : BOOL;
    bLenOk_o : BOOL;
END_VAR
r := FC_DL_McFrameSubheaderCheck(wSub := 16#01, byNet := 16#01, byPc := 16#01, wModuleIo := 16#01, byStation := 16#01, iReqLen := 1, iTotalLen := 1, bIs3E => bIs3E_o, bToCpu => bToCpu_o, bLenOk => bLenOk_o);
END_PROGRAM
