PROGRAM TC_FC_DL_UdsFrameSeedKeyXor
VAR
    r : BOOL;
    aKey_o : ARRAY[1..4] OF BYTE;
    bUnlocked_o : BOOL;
    bInvalid_o : BOOL;
    bCalcOk_o : BOOL;
END_VAR
r := FC_DL_UdsFrameSeedKeyXor(aSeed := [16#01, 16#01, 16#01, 16#01], nSeedLen := 1, nLevel := 1, aKey => aKey_o, bUnlocked => bUnlocked_o, bInvalid => bInvalid_o, bCalcOk => bCalcOk_o);
END_PROGRAM
