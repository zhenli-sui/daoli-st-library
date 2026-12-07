PROGRAM TC_FC_DL_OcppJsonMeterWhToKwh
VAR
    r : REAL;
    bBadUnit_o : BOOL;
    bIsReactive_o : BOOL;
END_VAR
r := FC_DL_OcppJsonMeterWhToKwh(nRawVal := 1, nUnit := 1, nMultiplier := 1, nDecimals := 1, bReactive := TRUE, bBadUnit => bBadUnit_o, bIsReactive => bIsReactive_o);
END_PROGRAM
