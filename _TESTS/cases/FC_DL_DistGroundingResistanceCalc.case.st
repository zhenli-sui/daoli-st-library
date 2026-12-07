PROGRAM TC_FC_DL_DistGroundingResistanceCalc
VAR
    r : REAL;
    rSingleOhm_o : REAL;
    rTotalOhm_o : REAL;
    rUtilPct_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DistGroundingResistanceCalc(rRhoOhmM := 1.0, rLenM := 1.0, rDiaM := 1.0, nRods := 1, rSpacingRatio := 1.0, rSeasonK := 1.0, rLimitOhm := 1.0, rSingleOhm => rSingleOhm_o, rTotalOhm => rTotalOhm_o, rUtilPct => rUtilPct_o, bOk => bOk_o);
END_PROGRAM
