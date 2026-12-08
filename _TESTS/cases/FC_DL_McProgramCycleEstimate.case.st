PROGRAM TC_FC_DL_McProgramCycleEstimate
VAR
    rCutLenMm : REAL;
    rFeedMmMin : REAL;
    rRapidLenMm : REAL;
    rRapidMmMin : REAL;
    nToolChange : INT;
    rTcSec : REAL;
    rDwellSec : REAL;
    rPartCount : REAL;
    rCutSec_o : REAL;
    rAuxSec_o : REAL;
    rCycleSec_o : REAL;
    rBatchHour_o : REAL;
END_VAR
FC_DL_McProgramCycleEstimate(rCutLenMm := 1850.0, rFeedMmMin := 320.0, rRapidLenMm := 2400.0, rRapidMmMin := 24000.0, nToolChange := 7, rTcSec := 4.2, rDwellSec := 12.0, rPartCount := 2.0, rCutSec => rCutSec_o, rAuxSec => rAuxSec_o, rCycleSec => rCycleSec_o, rBatchHour => rBatchHour_o);
END_PROGRAM
