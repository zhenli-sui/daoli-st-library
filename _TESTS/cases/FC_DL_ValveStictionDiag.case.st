PROGRAM TC_FC_DL_ValveStictionDiag
VAR
    r : BOOL;
    rLoopAreaPct2_o : REAL;
    rStictionIndex_o : REAL;
    bStiction_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_ValveStictionDiag(rAmpPct := 1.0, rGapPct := 1.0, nSamples := 1, rLoopAreaPct2 => rLoopAreaPct2_o, rStictionIndex => rStictionIndex_o, bStiction => bStiction_o, bValid => bValid_o);
END_PROGRAM
