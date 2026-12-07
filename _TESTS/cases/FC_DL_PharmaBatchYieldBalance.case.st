PROGRAM TC_FC_DL_PharmaBatchYieldBalance
VAR
    r : BOOL;
    rInTotal_o : REAL;
    rOutTotal_o : REAL;
    rYieldPct_o : REAL;
    rBalancePct_o : REAL;
    rLossPct_o : REAL;
    bBalanceOk_o : BOOL;
    bNegative_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaBatchYieldBalance(aIn := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nInN := 1, aOut := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nOutN := 1, rTolPct := 1.0, rInTotal => rInTotal_o, rOutTotal => rOutTotal_o, rYieldPct => rYieldPct_o, rBalancePct => rBalancePct_o, rLossPct => rLossPct_o, bBalanceOk => bBalanceOk_o, bNegative => bNegative_o, bValid => bValid_o);
END_PROGRAM
