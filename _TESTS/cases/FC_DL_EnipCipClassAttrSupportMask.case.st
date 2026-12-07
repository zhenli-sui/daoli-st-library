PROGRAM TC_FC_DL_EnipCipClassAttrSupportMask
VAR
    r : BOOL;
    wRequired_o : WORD;
    wMissing_o : WORD;
    nMissCnt_o : INT;
    bChecked_o : BOOL;
    bCompliant_o : BOOL;
END_VAR
r := FC_DL_EnipCipClassAttrSupportMask(nClassId := 1, wSupport := 16#01, wRequired => wRequired_o, wMissing => wMissing_o, nMissCnt => nMissCnt_o, bChecked => bChecked_o, bCompliant => bCompliant_o);
END_PROGRAM
