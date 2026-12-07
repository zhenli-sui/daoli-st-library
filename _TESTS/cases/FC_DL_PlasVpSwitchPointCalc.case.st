PROGRAM TC_FC_DL_PlasVpSwitchPointCalc
VAR
    r : BOOL;
    rTfill_o : REAL;
    rStroke_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasVpSwitchPointCalc(rShotCm3 := 1.0, rFlowCm3s := 1.0, rScrewArea := 1.0, rTpressS := 1.0, rTfill => rTfill_o, rStroke => rStroke_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
