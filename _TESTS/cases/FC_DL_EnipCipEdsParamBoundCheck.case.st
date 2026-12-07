PROGRAM TC_FC_DL_EnipCipEdsParamBoundCheck
VAR
    r : BOOL;
    bValid_o : BOOL;
    nReason_o : INT;
    dEffLo_o : DINT;
    dEffHi_o : DINT;
END_VAR
r := FC_DL_EnipCipEdsParamBoundCheck(nTypeCode := 1, dDef := 1, dLo := 1, dHi := 1, bValid => bValid_o, nReason => nReason_o, dEffLo => dEffLo_o, dEffHi => dEffHi_o);
END_PROGRAM
