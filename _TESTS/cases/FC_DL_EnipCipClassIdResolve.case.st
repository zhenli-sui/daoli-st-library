PROGRAM TC_FC_DL_EnipCipClassIdResolve
VAR
    r : BOOL;
    nClassName_o : INT;
    bStandard_o : BOOL;
    bVendor_o : BOOL;
    bReserved_o : BOOL;
    bUcmmOk_o : BOOL;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_EnipCipClassIdResolve(nClassId := 1, nClassName => nClassName_o, bStandard => bStandard_o, bVendor => bVendor_o, bReserved => bReserved_o, bUcmmOk => bUcmmOk_o, bKnown => bKnown_o);
END_PROGRAM
