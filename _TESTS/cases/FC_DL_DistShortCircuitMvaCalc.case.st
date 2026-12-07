PROGRAM TC_FC_DL_DistShortCircuitMvaCalc
VAR
    r : REAL;
    rZtotalOhm_o : REAL;
    rIkKa_o : REAL;
    rPeakKa_o : REAL;
    rScMva_o : REAL;
    bBreakerAdequate_o : BOOL;
    bThermalOk_o : BOOL;
END_VAR
r := FC_DL_DistShortCircuitMvaCalc(rSysMva := 1.0, rTrafoKva := 1.0, rTrafoUkPct := 1.0, rLineKm := 1.0, rLineROhmKm := 1.0, rLineXOhmKm := 1.0, rVnomKv := 1.0, rBreakerKa := 1.0, rZtotalOhm => rZtotalOhm_o, rIkKa => rIkKa_o, rPeakKa => rPeakKa_o, rScMva => rScMva_o, bBreakerAdequate => bBreakerAdequate_o, bThermalOk => bThermalOk_o);
END_PROGRAM
