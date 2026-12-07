PROGRAM TC_FC_DL_EnipCipAttrIdRangeCheck
VAR
    r : BOOL;
    bValid_o : BOOL;
    nZone_o : INT;
    bVendor_o : BOOL;
    bPortable_o : BOOL;
    nNote_o : INT;
END_VAR
r := FC_DL_EnipCipAttrIdRangeCheck(nAttr := 1, bClassLevel := TRUE, bValid => bValid_o, nZone => nZone_o, bVendor => bVendor_o, bPortable => bPortable_o, nNote => nNote_o);
END_PROGRAM
