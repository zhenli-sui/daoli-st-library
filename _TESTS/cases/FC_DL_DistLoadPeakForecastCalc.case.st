PROGRAM TC_FC_DL_DistLoadPeakForecastCalc
VAR
    r : REAL;
    rForecastKw_o : REAL;
    rPeakProjKw_o : REAL;
    rExceedKw_o : REAL;
    bWarn_o : BOOL;
END_VAR
r := FC_DL_DistLoadPeakForecastCalc(rDemandNowKw := 1.0, rDemandTrendKw := 1.0, rPeakMonthKw := 1.0, rAlpha := 1.0, rGrowthKwPerDay := 1.0, nDaysLeft := 1, rDeclaredKw := 1.0, rForecastKw => rForecastKw_o, rPeakProjKw => rPeakProjKw_o, rExceedKw => rExceedKw_o, bWarn => bWarn_o);
END_PROGRAM
