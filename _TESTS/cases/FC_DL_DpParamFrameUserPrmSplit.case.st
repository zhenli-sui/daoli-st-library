PROGRAM TC_FC_DL_DpParamFrameUserPrmSplit
VAR
    byP0 : BYTE;
    byP1 : BYTE;
    byP2 : BYTE;
    byP3 : BYTE;
    byP4 : BYTE;
    byP5 : BYTE;
    byP6 : BYTE;
    byP7 : BYTE;
    nWdgFact1_o : INT;
    nWdgFact2_o : INT;
    nMinTsdr_o : INT;
    nIdentNo_o : DINT;
    nGroupId_o : INT;
    bWdgValid_o : BOOL;
END_VAR
FC_DL_DpParamFrameUserPrmSplit(byP0 := 10, byP1 := 12, byP2 := 11, byP3 := 16#00, byP4 := 16#0A, byP5 := 16#C5, byP6 := 16#01, byP7 := 16#00, nWdgFact1 => nWdgFact1_o, nWdgFact2 => nWdgFact2_o, nMinTsdr => nMinTsdr_o, nIdentNo => nIdentNo_o, nGroupId => nGroupId_o, bWdgValid => bWdgValid_o);
END_PROGRAM
