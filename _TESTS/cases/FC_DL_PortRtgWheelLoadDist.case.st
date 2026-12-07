PROGRAM TC_FC_DL_PortRtgWheelLoadDist
VAR
    r : REAL;
    rMaxWheelT_o : REAL;
    rDiffPctOut_o : REAL;
    bOverDiff_o : BOOL;
END_VAR
r := FC_DL_PortRtgWheelLoadDist(rLoadT := 1.0, rTrolleyPosM := 1.0, rSpanM := 1.0, rSelfWTot := 1.0, rSelfWSea := 1.0, rMaxWheelT => rMaxWheelT_o, rDiffPctOut => rDiffPctOut_o, bOverDiff => bOverDiff_o);
END_PROGRAM
