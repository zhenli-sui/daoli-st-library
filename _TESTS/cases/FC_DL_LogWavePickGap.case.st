PROGRAM TC_FC_DL_LogWavePickGap
VAR
    r : BOOL;
    fLinePct_o : REAL;
    fPcsPct_o : REAL;
    nPcsGap_o : INT;
    bUnbalanced_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_LogWavePickGap(nLineTotal := 1, nLineDone := 1, nPcsTotal := 1, nPcsDone := 1, fLinePct => fLinePct_o, fPcsPct => fPcsPct_o, nPcsGap => nPcsGap_o, bUnbalanced => bUnbalanced_o, bOk => bOk_o);
END_PROGRAM
