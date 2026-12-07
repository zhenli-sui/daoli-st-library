PROGRAM TC_FC_DL_DistLineVoltageDropCalc
VAR
    r : BOOL;
    rDropV_o : REAL;
    rDropPct_o : REAL;
    rVendV_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DistLineVoltageDropCalc(rVnomV := 1.0, rLoadA := 1.0, rCosPhi := 1.0, rROhm := 1.0, rXOhm := 1.0, rLimitPct := 1.0, rDropV => rDropV_o, rDropPct => rDropPct_o, rVendV => rVendV_o, bOk => bOk_o);
END_PROGRAM
