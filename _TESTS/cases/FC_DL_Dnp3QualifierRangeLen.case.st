PROGRAM TC_FC_DL_Dnp3QualifierRangeLen
VAR
    r : BOOL;
    nRangeBytes_o : INT;
    nPrefixBytes_o : INT;
    bStartStop_o : BOOL;
    bAllObjects_o : BOOL;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_Dnp3QualifierRangeLen(nQual := 1, nRangeBytes => nRangeBytes_o, nPrefixBytes => nPrefixBytes_o, bStartStop => bStartStop_o, bAllObjects => bAllObjects_o, bKnown => bKnown_o);
END_PROGRAM
