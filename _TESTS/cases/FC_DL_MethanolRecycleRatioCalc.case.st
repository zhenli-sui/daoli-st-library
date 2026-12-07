PROGRAM TC_FC_DL_MethanolRecycleRatioCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rLoopRatio_o : REAL;
    rOverallConvPct_o : REAL;
    bRatioHigh_o : BOOL;
    bInertHigh_o : BOOL;
    rPurgeSuggestPct_o : REAL;
END_VAR
r := FC_DL_MethanolRecycleRatioCalc(rLoopFlow := 1.0, rFreshFlow := 1.0, rFreshFlowMin := 1.0, rInertPct := 1.0, rInertMax := 1.0, bValid => bValid_o, rLoopRatio => rLoopRatio_o, rOverallConvPct => rOverallConvPct_o, bRatioHigh => bRatioHigh_o, bInertHigh => bInertHigh_o, rPurgeSuggestPct => rPurgeSuggestPct_o);
END_PROGRAM
