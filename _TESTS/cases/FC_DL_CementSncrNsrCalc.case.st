PROGRAM TC_FC_DL_CementSncrNsrCalc
VAR
    r : BOOL;
    fNoXRemovedKgH_o : REAL;
    fNh3MolH_o : REAL;
    fNh3KgH_o : REAL;
    fSolutionKgH_o : REAL;
    bNsrHigh_o : BOOL;
    bNsrLow_o : BOOL;
END_VAR
r := FC_DL_CementSncrNsrCalc(fNoXInMgNm3 := 1.0, fNoXOutMgNm3 := 1.0, fGasFlowNm3h := 1.0, fNsr := 1.0, fNh3ConcPct := 1.0, fNoXRemovedKgH => fNoXRemovedKgH_o, fNh3MolH => fNh3MolH_o, fNh3KgH => fNh3KgH_o, fSolutionKgH => fSolutionKgH_o, bNsrHigh => bNsrHigh_o, bNsrLow => bNsrLow_o);
END_PROGRAM
