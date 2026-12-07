PROGRAM TC_FC_DL_EnipCipAssemblyInstanceSize
VAR
    r : BOOL;
    bValid_o : BOOL;
    bMatch_o : BOOL;
    nDiffO2T_o : INT;
    nDiffT2O_o : INT;
    bTooLarge_o : BOOL;
END_VAR
r := FC_DL_EnipCipAssemblyInstanceSize(nDecO2T := 1, nDecT2O := 1, nActO2T := 1, nActT2O := 1, bValid => bValid_o, bMatch => bMatch_o, nDiffO2T => nDiffO2T_o, nDiffT2O => nDiffT2O_o, bTooLarge => bTooLarge_o);
END_PROGRAM
