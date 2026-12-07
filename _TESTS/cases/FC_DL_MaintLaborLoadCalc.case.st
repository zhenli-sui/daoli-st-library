PROGRAM TC_FC_DL_MaintLaborLoadCalc
VAR
    r : REAL;
    rAvailManH_o : REAL;
    rLoadPct_o : REAL;
    rGapManH_o : REAL;
    nNeedPeople_o : INT;
    nVerdict_o : INT;
END_VAR
r := FC_DL_MaintLaborLoadCalc(rDemandManH := 1.0, nPeople := 1, rShiftH := 1.0, rAttendance := 1.0, rAvailManH => rAvailManH_o, rLoadPct => rLoadPct_o, rGapManH => rGapManH_o, nNeedPeople => nNeedPeople_o, nVerdict => nVerdict_o);
END_PROGRAM
