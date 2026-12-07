PROGRAM TC_FC_DL_SerialBcdToIntSafe
VAR
    r : BOOL;
    nValue_o : INT;
    nBadNibble_o : INT;
    bValid_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SerialBcdToIntSafe(nByteHi := 1, nByteLo := 1, nBytes := 1, nValue => nValue_o, nBadNibble => nBadNibble_o, bValid => bValid_o, bOk => bOk_o);
END_PROGRAM
