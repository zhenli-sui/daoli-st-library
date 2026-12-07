PROGRAM TC_FC_DL_PvSoilingLossEstimate
VAR
    r : BOOL;
    fSoilingPct_o : REAL;
    fDailyRatePct_o : REAL;
    bRainReset_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PvSoilingLossEstimate(fIClean := 1.0, fIMeas := 1.0, fRain24h := 1.0, nDaysSinceClean := 1, fRainResetMm := 1.0, fSoilingPct => fSoilingPct_o, fDailyRatePct => fDailyRatePct_o, bRainReset => bRainReset_o, bOk => bOk_o);
END_PROGRAM
