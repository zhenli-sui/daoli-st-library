PROGRAM TC_FC_DL_HartUnitCodeFrameMap
VAR
    byUnit : BYTE;
    nDimCode_o : INT;
    rToSi_o : REAL;
    bTempAbs_o : BOOL;
    bKnown_o : BOOL;
END_VAR
FC_DL_HartUnitCodeFrameMap(byUnit := 16#07, nDimCode => nDimCode_o, rToSi => rToSi_o, bTempAbs => bTempAbs_o, bKnown => bKnown_o);
END_PROGRAM
