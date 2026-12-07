PROGRAM TC_FC_DL_SunSpecModbusBitfieldStatus
VAR
    r : INT;
    abBit_o : ARRAY[0..15] OF BOOL;
    nReserved_o : INT;
    bDefMismatch_o : BOOL;
END_VAR
r := FC_DL_SunSpecModbusBitfieldStatus(nWord := 1, nDefMask := 1, bIs32 := TRUE, abBit => abBit_o, nReserved => nReserved_o, bDefMismatch => bDefMismatch_o);
END_PROGRAM
