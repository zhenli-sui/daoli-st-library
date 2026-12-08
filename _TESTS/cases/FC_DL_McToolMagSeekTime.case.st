PROGRAM TC_FC_DL_McToolMagSeekTime
VAR
    nMagSize : INT;
    nFromPos : INT;
    nToPos : INT;
    rStepSec : REAL;
    rArmSec : REAL;
    rTargetSec : REAL;
    nPathLen_o : INT;
    rSeekSec_o : REAL;
    rTotalSec_o : REAL;
    bOverCycle_o : BOOL;
END_VAR
FC_DL_McToolMagSeekTime(nMagSize := 24, nFromPos := 22, nToPos := 3, rStepSec := 0.35, rArmSec := 2.4, rTargetSec := 4.0, nPathLen => nPathLen_o, rSeekSec => rSeekSec_o, rTotalSec => rTotalSec_o, bOverCycle => bOverCycle_o);
END_PROGRAM
