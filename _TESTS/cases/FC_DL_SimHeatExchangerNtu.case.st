PROGRAM TC_FC_DL_SimHeatExchangerNtu
VAR
    r : BOOL;
    rQ_o : REAL;
    rThOut_o : REAL;
    rTcOut_o : REAL;
    rEps_o : REAL;
    rNtu_o : REAL;
    rCr_o : REAL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_SimHeatExchangerNtu(rMdHot := 1.0, rCpHot := 1.0, rThIn := 1.0, rMdCold := 1.0, rCpCold := 1.0, rTcIn := 1.0, rUA := 1.0, bCounterFlow := TRUE, rQ => rQ_o, rThOut => rThOut_o, rTcOut => rTcOut_o, rEps => rEps_o, rNtu => rNtu_o, rCr => rCr_o, bValid => bValid_o);
END_PROGRAM
