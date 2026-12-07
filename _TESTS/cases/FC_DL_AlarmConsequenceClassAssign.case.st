PROGRAM TC_FC_DL_AlarmConsequenceClassAssign
VAR
    r : INT;
    nClass_o : INT;
    nLimitSec_o : INT;
    bAutoAct_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_AlarmConsequenceClassAssign(bSafety := TRUE, bEnviron := TRUE, bQuality := TRUE, bOutput := TRUE, bCost := TRUE, nClass => nClass_o, nLimitSec => nLimitSec_o, bAutoAct => bAutoAct_o, bValid => bValid_o);
END_PROGRAM
