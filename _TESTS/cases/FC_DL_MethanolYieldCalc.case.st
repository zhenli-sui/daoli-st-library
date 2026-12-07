PROGRAM TC_FC_DL_MethanolYieldCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rEffectiveGas_o : REAL;
    rMethanolYield_o : REAL;
    rGasUtilPct_o : REAL;
    rYieldDevPct_o : REAL;
    bYieldLow_o : BOOL;
END_VAR
r := FC_DL_MethanolYieldCalc(rFreshFlow := 1.0, rCoPct := 1.0, rCo2Pct := 1.0, rCrudeFlow := 1.0, rCrudeMethanolPct := 1.0, rLoopConvPct := 1.0, rTheoryYield := 1.0, bValid => bValid_o, rEffectiveGas => rEffectiveGas_o, rMethanolYield => rMethanolYield_o, rGasUtilPct => rGasUtilPct_o, rYieldDevPct => rYieldDevPct_o, bYieldLow => bYieldLow_o);
END_PROGRAM
