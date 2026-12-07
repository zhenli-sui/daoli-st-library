PROGRAM TC_FC_DL_EnipCipInstanceRangeCheck
VAR
    r : BOOL;
    bValid_o : BOOL;
    bClassLevel_o : BOOL;
    bWildcard_o : BOOL;
    nReason_o : INT;
    bServiceChecked_o : BOOL;
END_VAR
r := FC_DL_EnipCipInstanceRangeCheck(nService := 1, nInst := 1, nAttr := 1, bValid => bValid_o, bClassLevel => bClassLevel_o, bWildcard => bWildcard_o, nReason => nReason_o, bServiceChecked => bServiceChecked_o);
END_PROGRAM
