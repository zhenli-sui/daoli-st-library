PROGRAM TC_FC_DL_SolenoidCoilHealthDiag
VAR
    r : BOOL;
    rRohm_o : REAL;
    rR25Ohm_o : REAL;
    rDevPct_o : REAL;
    nState_o : INT;
END_VAR
r := FC_DL_SolenoidCoilHealthDiag(rVoltV := 1.0, rAmpA := 1.0, rTempC := 1.0, rR0Ohm := 1.0, rRohm => rRohm_o, rR25Ohm => rR25Ohm_o, rDevPct => rDevPct_o, nState => nState_o);
END_PROGRAM
