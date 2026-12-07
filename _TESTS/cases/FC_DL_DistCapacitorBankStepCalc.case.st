PROGRAM TC_FC_DL_DistCapacitorBankStepCalc
VAR
    r : INT;
    nSuggestStep_o : INT;
    rRequiredKvar_o : REAL;
    rAchievedPf_o : REAL;
    nAction_o : INT;
    bOverComp_o : BOOL;
END_VAR
r := FC_DL_DistCapacitorBankStepCalc(rActiveKw := 1.0, rReactiveKvar := 1.0, rPfTarget := 1.0, rStepKvar := 1.0, nMaxStep := 1, nCurrentStep := 1, nSuggestStep => nSuggestStep_o, rRequiredKvar => rRequiredKvar_o, rAchievedPf => rAchievedPf_o, nAction => nAction_o, bOverComp => bOverComp_o);
END_PROGRAM
