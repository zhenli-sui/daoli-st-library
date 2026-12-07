PROGRAM TC_FC_DL_PortReeferTempDeviation
VAR
    r : BOOL;
    rAccOut_o : REAL;
    rDevC_o : REAL;
    bSpikeFail_o : BOOL;
END_VAR
r := FC_DL_PortReeferTempDeviation(rBoxC := 1.0, rSetC := 1.0, rBandC := 1.0, rDtS := 1.0, rAccDegH := 1.0, rAccLimitDegH := 1.0, rAccOut => rAccOut_o, rDevC => rDevC_o, bSpikeFail => bSpikeFail_o);
END_PROGRAM
