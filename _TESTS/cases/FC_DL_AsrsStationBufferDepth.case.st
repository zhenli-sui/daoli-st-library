PROGRAM TC_FC_DL_AsrsStationBufferDepth
VAR
    nBufferSlots : INT;
    nOccupied : INT;
    rArriveSec : REAL;
    rClearSec : REAL;
    nBatchSize : INT;
    nFreeSlots_o : INT;
    nCanAccept_o : INT;
    rBlockInSec_o : REAL;
    bBlockNow_o : BOOL;
END_VAR
FC_DL_AsrsStationBufferDepth(nBufferSlots := 8, nOccupied := 5, rArriveSec := 45.0, rClearSec := 60.0, nBatchSize := 6, nFreeSlots => nFreeSlots_o, nCanAccept => nCanAccept_o, rBlockInSec => rBlockInSec_o, bBlockNow => bBlockNow_o);
END_PROGRAM
