PROGRAM TC_FC_DL_DpFrameFcsCalc
VAR
    byDa : BYTE;
    bySa : BYTE;
    byFc : BYTE;
    byDataSum : BYTE;
    byRxFcs : BYTE;
    byFcs_o : BYTE;
    bMatch_o : BOOL;
END_VAR
FC_DL_DpFrameFcsCalc(byDa := 16#05, bySa := 16#02, byFc := 16#49, byDataSum := 16#30, byRxFcs := 16#80, byFcs => byFcs_o, bMatch => bMatch_o);
END_PROGRAM
