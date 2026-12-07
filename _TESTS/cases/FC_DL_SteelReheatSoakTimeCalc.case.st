PROGRAM TC_FC_DL_SteelReheatSoakTimeCalc
VAR
    r : BOOL;
    rTreq_o : REAL;
    rTact_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelReheatSoakTimeCalc(rThickMm := 1.0, rFurnaceLenM := 1.0, rPaceMpm := 1.0, rTreq => rTreq_o, rTact => rTact_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
