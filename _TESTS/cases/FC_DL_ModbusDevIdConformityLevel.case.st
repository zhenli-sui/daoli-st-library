PROGRAM TC_FC_DL_ModbusDevIdConformityLevel
VAR
    r : BOOL;
    bIndividual_o : BOOL;
    nTier_o : INT;
    nMaxObjId_o : INT;
    bDeclared_o : BOOL;
    bWarn_o : BOOL;
END_VAR
r := FC_DL_ModbusDevIdConformityLevel(nLevel := 1, bIndividual => bIndividual_o, nTier => nTier_o, nMaxObjId => nMaxObjId_o, bDeclared => bDeclared_o, bWarn => bWarn_o);
END_PROGRAM
