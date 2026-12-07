PROGRAM TC_FC_DL_CementSpBoilerSteamCalc
VAR
    r : BOOL;
    fHeatKjH_o : REAL;
    fPowerKw_o : REAL;
    fSteamKgH_o : REAL;
END_VAR
r := FC_DL_CementSpBoilerSteamCalc(fGasKgH := 1.0, fCpKjKgK := 1.0, fInletTempC := 1.0, fOutletTempC := 1.0, fSteamEnthalpy := 1.0, fFeedEnthalpy := 1.0, fBlowdownPct := 1.0, fHeatKjH => fHeatKjH_o, fPowerKw => fPowerKw_o, fSteamKgH => fSteamKgH_o);
END_PROGRAM
