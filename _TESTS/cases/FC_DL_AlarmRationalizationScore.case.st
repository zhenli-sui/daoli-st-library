PROGRAM TC_FC_DL_AlarmRationalizationScore
VAR
    r : INT;
    nScore_o : INT;
    nRepeatPen_o : INT;
    nActionPen_o : INT;
    nEffectPen_o : INT;
    nVerdict_o : INT;
END_VAR
r := FC_DL_AlarmRationalizationScore(nRepeat := 1, nActionPct := 1, nEffectPct := 1, bSafetyTag := TRUE, nScore => nScore_o, nRepeatPen => nRepeatPen_o, nActionPen => nActionPen_o, nEffectPen => nEffectPen_o, nVerdict => nVerdict_o);
END_PROGRAM
