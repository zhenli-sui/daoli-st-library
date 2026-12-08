PROGRAM TC_FC_DL_McPalletChangerCycle
VAR
    rClampSec : REAL;
    rRotateSec : REAL;
    rLiftSec : REAL;
    rMachSec : REAL;
    nStations : INT;
    rCycleSec_o : REAL;
    rOverlapPct_o : REAL;
    rEffCycSec_o : REAL;
END_VAR
FC_DL_McPalletChangerCycle(rClampSec := 6.0, rRotateSec := 9.0, rLiftSec := 4.0, rMachSec := 28.0, nStations := 2, rCycleSec => rCycleSec_o, rOverlapPct => rOverlapPct_o, rEffCycSec => rEffCycSec_o);
END_PROGRAM
