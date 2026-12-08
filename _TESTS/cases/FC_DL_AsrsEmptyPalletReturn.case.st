PROGRAM TC_FC_DL_AsrsEmptyPalletReturn
VAR
    nOutbound : INT;
    nInbound : INT;
    nBufferSlots : INT;
    nPerTrip : INT;
    rDelayMin : REAL;
    rPeriodMin : REAL;
    nNetEmpty_o : INT;
    nTripsNeed_o : INT;
    bBufferRisk_o : BOOL;
END_VAR
FC_DL_AsrsEmptyPalletReturn(nOutbound := 120, nInbound := 80, nBufferSlots := 30, nPerTrip := 12, rDelayMin := 15.0, rPeriodMin := 60.0, nNetEmpty => nNetEmpty_o, nTripsNeed => nTripsNeed_o, bBufferRisk => bBufferRisk_o);
END_PROGRAM
