PROGRAM TC_FC_DL_AsrsLiftLevelAlignTol
VAR
    rLevelPitch : REAL;
    rStopDev : REAL;
    nLevelNo : INT;
    rRailErr : REAL;
    rForkGap : REAL;
    rWinHalf_o : REAL;
    rConsumed_o : REAL;
    bAlignOk_o : BOOL;
END_VAR
FC_DL_AsrsLiftLevelAlignTol(rLevelPitch := 3000.0, rStopDev := -2.5, nLevelNo := 6, rRailErr := 0.8, rForkGap := 60.0, rWinHalf => rWinHalf_o, rConsumed => rConsumed_o, bAlignOk => bAlignOk_o);
END_PROGRAM
