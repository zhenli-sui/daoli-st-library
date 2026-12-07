PROGRAM TC_FC_DL_CeramicShrinkageCompensation
VAR
    r : BOOL;
    rMoldMm_o : REAL;
    rGreenMm_o : REAL;
    bPlausible_o : BOOL;
    rAllowMm_o : REAL;
END_VAR
r := FC_DL_CeramicShrinkageCompensation(rFinalMm := 1.0, rShrinkPct := 1.0, rMoldMm => rMoldMm_o, rGreenMm => rGreenMm_o, bPlausible => bPlausible_o, rAllowMm => rAllowMm_o);
END_PROGRAM
