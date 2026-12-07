PROGRAM TC_FC_DL_PharmaFilterBubblePoint
VAR
    r : BOOL;
    rNormFlow_o : REAL;
    bBpOk_o : BOOL;
    bDiffOk_o : BOOL;
    bPass_o : BOOL;
    nFailCode_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaFilterBubblePoint(rBpMeasured := 1.0, rBpLimit := 1.0, rDiffFlow := 1.0, rDiffLimit := 1.0, rArea := 1.0, rNormFlow => rNormFlow_o, bBpOk => bBpOk_o, bDiffOk => bDiffOk_o, bPass => bPass_o, nFailCode => nFailCode_o, bValid => bValid_o);
END_PROGRAM
