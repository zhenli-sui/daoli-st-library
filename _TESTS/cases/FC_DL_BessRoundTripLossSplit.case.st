PROGRAM TC_FC_DL_BessRoundTripLossSplit
VAR
    r : BOOL;
    fRtePct_o : REAL;
    fRteExAuxPct_o : REAL;
    fAuxSharePct_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_BessRoundTripLossSplit(fEinKwh := 1.0, fEoutKwh := 1.0, fAuxKw := 1.0, fHours := 1.0, fRtePct => fRtePct_o, fRteExAuxPct => fRteExAuxPct_o, fAuxSharePct => fAuxSharePct_o, bOk => bOk_o);
END_PROGRAM
