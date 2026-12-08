PROGRAM TC_FC_DL_DpDataExchangeFrameSplit
VAR
    byFc : BYTE;
    nDataBytes : INT;
    nCfgInLen : INT;
    nFcLen_o : INT;
    bLenAgree_o : BOOL;
    nInLen_o : INT;
    nOutLen_o : INT;
    bConsistent_o : BOOL;
END_VAR
FC_DL_DpDataExchangeFrameSplit(byFc := 16#08, nDataBytes := 8, nCfgInLen := 4, nFcLen => nFcLen_o, bLenAgree => bLenAgree_o, nInLen => nInLen_o, nOutLen => nOutLen_o, bConsistent => bConsistent_o);
END_PROGRAM
