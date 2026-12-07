PROGRAM TC_FC_DL_Dnp3AppCtrlParse
VAR
    r : BOOL;
    bFir_o : BOOL;
    bFin_o : BOOL;
    bCon_o : BOOL;
    bUns_o : BOOL;
    nSeq_o : INT;
    bSolicited_o : BOOL;
    bSingleFrag_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_Dnp3AppCtrlParse(nCtrl := 1, bFir => bFir_o, bFin => bFin_o, bCon => bCon_o, bUns => bUns_o, nSeq => nSeq_o, bSolicited => bSolicited_o, bSingleFrag => bSingleFrag_o, bOk => bOk_o);
END_PROGRAM
