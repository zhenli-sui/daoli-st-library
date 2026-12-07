PROGRAM TC_FC_DL_SimAgitatorPower
VAR
    r : BOOL;
    rRe_o : REAL;
    rPowerW_o : REAL;
    rPowerPerM3_o : REAL;
    rTipSpeed_o : REAL;
    rMixTimeS_o : REAL;
    nRegime_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_SimAgitatorPower(rNp := 1.0, rRho := 1.0, rN := 1.0, rD := 1.0, rMu := 1.0, rTankD := 1.0, rVol := 1.0, rMixNum := 1.0, rRe => rRe_o, rPowerW => rPowerW_o, rPowerPerM3 => rPowerPerM3_o, rTipSpeed => rTipSpeed_o, rMixTimeS => rMixTimeS_o, nRegime => nRegime_o, bValid => bValid_o);
END_PROGRAM
