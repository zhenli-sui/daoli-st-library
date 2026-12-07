PROGRAM TC_FC_DL_CmDiagDuvalTriangleZone
VAR
    r : BOOL;
    rPch4_o : REAL;
    rPc2h4_o : REAL;
    rPc2h2_o : REAL;
    iZone_o : INT;
END_VAR
r := FC_DL_CmDiagDuvalTriangleZone(rCH4 := 1.0, rC2H4 := 1.0, rC2H2 := 1.0, rPch4 => rPch4_o, rPc2h4 => rPc2h4_o, rPc2h2 => rPc2h2_o, iZone => iZone_o);
END_PROGRAM
