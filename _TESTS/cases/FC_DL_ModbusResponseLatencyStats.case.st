PROGRAM TC_FC_DL_ModbusResponseLatencyStats
VAR
    r : BOOL;
    nSamples_o : INT;
    nAvgMs_o : INT;
    nMaxMs_o : INT;
    nTimeoutPermille_o : INT;
    nP95Ms_o : INT;
    bQualityOk_o : BOOL;
END_VAR
r := FC_DL_ModbusResponseLatencyStats(nLatMs := 1, bTimeout := TRUE, bSample := TRUE, bReset := TRUE, nBudgetMs := 1, nSamples => nSamples_o, nAvgMs => nAvgMs_o, nMaxMs => nMaxMs_o, nTimeoutPermille => nTimeoutPermille_o, nP95Ms => nP95Ms_o, bQualityOk => bQualityOk_o);
END_PROGRAM
