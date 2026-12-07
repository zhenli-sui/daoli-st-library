PROGRAM TC_FC_DL_SunSpecModbusNaSentinel
VAR
    r : BOOL;
    nWhich_o : INT;
END_VAR
r := FC_DL_SunSpecModbusNaSentinel(nRaw := 1, nType := 1, nScale := 1, nWhich => nWhich_o);
END_PROGRAM
