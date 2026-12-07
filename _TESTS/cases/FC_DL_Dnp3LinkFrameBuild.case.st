PROGRAM TC_FC_DL_Dnp3LinkFrameBuild
VAR
    r : BOOL;
    aFrm_o : ARRAY[1..64] OF BYTE;
    nFrmLen_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_Dnp3LinkFrameBuild(nCtrl := 1, nDst := 1, nSrc := 1, aPay := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nPayLen := 1, aFrm => aFrm_o, nFrmLen => nFrmLen_o, bOk => bOk_o);
END_PROGRAM
