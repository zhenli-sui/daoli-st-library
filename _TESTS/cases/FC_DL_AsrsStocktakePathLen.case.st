PROGRAM TC_FC_DL_AsrsStocktakePathLen
VAR
    nAisles : INT;
    nColsPerAisle : INT;
    rColPitch : REAL;
    nLayers : INT;
    nMode : INT;
    rStopSec : REAL;
    rPathM_o : REAL;
    rManHour_o : REAL;
END_VAR
FC_DL_AsrsStocktakePathLen(nAisles := 6, nColsPerAisle := 40, rColPitch := 1.1, nLayers := 9, nMode := 1, rStopSec := 4.0, rPathM => rPathM_o, rManHour => rManHour_o);
END_PROGRAM
