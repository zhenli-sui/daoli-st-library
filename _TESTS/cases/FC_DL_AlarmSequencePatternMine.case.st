PROGRAM TC_FC_DL_AlarmSequencePatternMine
VAR
    r : BOOL;
    nMatchCount_o : INT;
    fRatePerH_o : REAL;
    bFrequent_o : BOOL;
    bChainLikely_o : BOOL;
END_VAR
r := FC_DL_AlarmSequencePatternMine(aSeq := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nSeqLen := 1, aPattern := [1, 1, 1, 1], nPatLen := 1, fWindowH := 1.0, nMatchCount => nMatchCount_o, fRatePerH => fRatePerH_o, bFrequent => bFrequent_o, bChainLikely => bChainLikely_o);
END_PROGRAM
