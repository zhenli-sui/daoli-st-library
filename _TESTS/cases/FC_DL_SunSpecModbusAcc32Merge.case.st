PROGRAM TC_FC_DL_SunSpecModbusAcc32Merge
VAR
    r : LREAL;
    bNa_o : BOOL;
    nV_o : LREAL;
END_VAR
r := FC_DL_SunSpecModbusAcc32Merge(nHighW := 1, nLowW := 1, rSf := 1.0, bNa => bNa_o, nV => nV_o);
END_PROGRAM
