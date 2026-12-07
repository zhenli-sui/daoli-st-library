PROGRAM TC_FC_DL_SerialByteOrderSwap32
VAR
    r : BOOL;
    dwOut_o : DWORD;
    dwCdab_o : DWORD;
    dwBadc_o : DWORD;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SerialByteOrderSwap32(dwIn := 16#01, nOrder := 1, dwOut => dwOut_o, dwCdab => dwCdab_o, dwBadc => dwBadc_o, bOk => bOk_o);
END_PROGRAM
