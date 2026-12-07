PROGRAM TC_FC_DL_SerialGrayCodeToBinary
VAR
    r : BOOL;
    nBin_o : INT;
    nFlipBits_o : INT;
    bMultiFlip_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SerialGrayCodeToBinary(nGray := 1, nPrevBin := 1, nBin => nBin_o, nFlipBits => nFlipBits_o, bMultiFlip => bMultiFlip_o, bOk => bOk_o);
END_PROGRAM
