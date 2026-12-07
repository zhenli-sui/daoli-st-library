PROGRAM TC_FC_DL_PortQuayCraneSwayAngle
VAR
    r : REAL;
    rPeriodS_o : REAL;
    rGain_o : REAL;
    bShortRope_o : BOOL;
END_VAR
r := FC_DL_PortQuayCraneSwayAngle(rRopeLenM := 1.0, rTrolleyAcc := 1.0, rGravity := 1.0, rDampRatio := 1.0, rPeriodS => rPeriodS_o, rGain => rGain_o, bShortRope => bShortRope_o);
END_PROGRAM
