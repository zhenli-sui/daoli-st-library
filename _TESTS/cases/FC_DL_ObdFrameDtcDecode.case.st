PROGRAM TC_FC_DL_ObdFrameDtcDecode
VAR
    r : BOOL;
    iSystem_o : INT;
    nDtcBody_o : INT;
    nFirstDigit_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_ObdFrameDtcDecode(nDtcHi := 1, nDtcLo := 1, iSystem => iSystem_o, nDtcBody => nDtcBody_o, nFirstDigit => nFirstDigit_o, bValid => bValid_o);
END_PROGRAM
