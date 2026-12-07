PROGRAM TC_FC_DL_EnipCipIdentityAttrMap
VAR
    r : INT;
    nTypeCode_o : INT;
    nWidth_o : INT;
    nOffset_o : INT;
    bVarLen_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_EnipCipIdentityAttrMap(nAttr := 1, bHasTypeCode := TRUE, nTypeCode => nTypeCode_o, nWidth => nWidth_o, nOffset => nOffset_o, bVarLen => bVarLen_o, bValid => bValid_o);
END_PROGRAM
