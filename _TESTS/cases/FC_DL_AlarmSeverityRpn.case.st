PROGRAM TC_FC_DL_AlarmSeverityRpn
VAR
    r : INT;
    nRpn_o : INT;
    nClass_o : INT;
    bSafety_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_AlarmSeverityRpn(nS := 1, nO := 1, nD := 1, nRpn => nRpn_o, nClass => nClass_o, bSafety => bSafety_o, bValid => bValid_o);
END_PROGRAM
