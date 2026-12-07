PROGRAM TC_FC_DL_CeramicPressCycleOutput
VAR
    r : BOOL;
    rPcsHour_o : REAL;
    rPcsDay_o : REAL;
    rStrokesHour_o : REAL;
    bCycleValid_o : BOOL;
END_VAR
r := FC_DL_CeramicPressCycleOutput(rCycleS := 1.0, nCavities := 1, rOeePct := 1.0, rHoursDay := 1.0, rPcsHour => rPcsHour_o, rPcsDay => rPcsDay_o, rStrokesHour => rStrokesHour_o, bCycleValid => bCycleValid_o);
END_PROGRAM
