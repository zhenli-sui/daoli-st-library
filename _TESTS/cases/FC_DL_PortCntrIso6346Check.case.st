PROGRAM TC_FC_DL_PortCntrIso6346Check
VAR
    r : BOOL;
    nCalc_o : INT;
    bCharBad_o : BOOL;
END_VAR
r := FC_DL_PortCntrIso6346Check(anOwnerCode := [1, 1, 1, 1], anSerial := [1, 1, 1, 1, 1, 1], nCheck := 1, nCalc => nCalc_o, bCharBad => bCharBad_o);
END_PROGRAM
