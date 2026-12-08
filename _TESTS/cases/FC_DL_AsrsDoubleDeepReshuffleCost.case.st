PROGRAM TC_FC_DL_AsrsDoubleDeepReshuffleCost
VAR
    nBlockBoxes : INT;
    rMoveCycle : REAL;
    rAisleFactor : REAL;
    rSlotValue : REAL;
    rCostSec_o : REAL;
    bWorthIt_o : BOOL;
    nExtraMoves_o : INT;
END_VAR
FC_DL_AsrsDoubleDeepReshuffleCost(nBlockBoxes := 1, rMoveCycle := 95.0, rAisleFactor := 1.2, rSlotValue := 300.0, rCostSec => rCostSec_o, bWorthIt => bWorthIt_o, nExtraMoves => nExtraMoves_o);
END_PROGRAM
