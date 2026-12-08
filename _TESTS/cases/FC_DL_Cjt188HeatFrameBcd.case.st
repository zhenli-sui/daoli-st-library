PROGRAM TC_FC_DL_Cjt188HeatFrameBcd
VAR
    byB0 : BYTE;
    byB1 : BYTE;
    byB2 : BYTE;
    byB3 : BYTE;
    byB4 : BYTE;
    rScale : REAL;
    rValue_o : REAL;
    bBcdValid_o : BOOL;
    bOverflow_o : BOOL;
END_VAR
FC_DL_Cjt188HeatFrameBcd(byB0 := 16#00, byB1 := 16#00, byB2 := 16#12, byB3 := 16#34, byB4 := 16#56, rScale := 0.01, rValue => rValue_o, bBcdValid => bBcdValid_o, bOverflow => bOverflow_o);
END_PROGRAM
