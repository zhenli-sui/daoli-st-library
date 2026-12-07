PROGRAM TC_FC_DL_CncTaylorSpeedForLife
VAR
    r : BOOL;
    fSpeed_o : REAL;
    fExpUsed_o : REAL;
    bTooSlow_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_CncTaylorSpeedForLife(fC := 1.0, fLifeMin := 1.0, nExpCode := 1, fSpeed => fSpeed_o, fExpUsed => fExpUsed_o, bTooSlow => bTooSlow_o, bOk => bOk_o);
END_PROGRAM
