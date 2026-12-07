PROGRAM TC_FC_DL_Can_SigScaleApply
VAR
    r : BOOL;
    fPhys_o : REAL;
    nRaw_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_Can_SigScaleApply(aData := [1, 1, 1, 1, 1, 1, 1, 1], nStartBit := 1, nLength := 1, bMotorola := TRUE, fFactor := 1.0, fOffset := 1.0, fPhys => fPhys_o, nRaw => nRaw_o, bOk => bOk_o);
END_PROGRAM
