PROGRAM TC_FC_DL_AlarmThresholdDriftLearn
VAR
    r : BOOL;
    fEwma_o : REAL;
    fSigma_o : REAL;
    fHiLimit_o : REAL;
    fLoLimit_o : REAL;
    bOutOfBand_o : BOOL;
    bWarmup_o : BOOL;
END_VAR
r := FC_DL_AlarmThresholdDriftLearn(fSample := 1.0, fPrevEwma := 1.0, fPrevVar := 1.0, fLambda := 1.0, fKSigma := 1.0, nLearnCycles := 1, fEwma => fEwma_o, fSigma => fSigma_o, fHiLimit => fHiLimit_o, fLoLimit => fLoLimit_o, bOutOfBand => bOutOfBand_o, bWarmup => bWarmup_o);
END_PROGRAM
