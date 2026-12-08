PROGRAM TC_FC_DL_HartFrameChecksumXor
VAR
    byB0 : BYTE;
    byB1 : BYTE;
    byB2 : BYTE;
    byB3 : BYTE;
    byB4 : BYTE;
    byB5 : BYTE;
    nLen : INT;
    byAcc : BYTE;
    byRx : BYTE;
    byCalc_o : BYTE;
    bMatch_o : BOOL;
END_VAR
FC_DL_HartFrameChecksumXor(byB0 := 16#02, byB1 := 16#80, byB2 := 16#00, byB3 := 16#00, byB4 := 16#00, byB5 := 16#00, nLen := 3, byAcc := 16#00, byRx := 16#82, byCalc => byCalc_o, bMatch => bMatch_o);
END_PROGRAM
