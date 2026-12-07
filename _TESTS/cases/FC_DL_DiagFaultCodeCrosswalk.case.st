PROGRAM TC_FC_DL_DiagFaultCodeCrosswalk
VAR
    r : BOOL;
    nCanon_o : INT;
    bMapped_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DiagFaultCodeCrosswalk(nVendor := 1, nCode := 1, nCanon => nCanon_o, bMapped => bMapped_o, bOk => bOk_o);
END_PROGRAM
