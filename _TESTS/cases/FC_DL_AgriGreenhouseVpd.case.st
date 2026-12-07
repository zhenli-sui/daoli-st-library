PROGRAM TC_FC_DL_AgriGreenhouseVpd
VAR
    r : BOOL;
    fSvpKpa_o : REAL;
    fVpdKpa_o : REAL;
    bTooDry_o : BOOL;
    bCondenseRisk_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriGreenhouseVpd(fTempC := 1.0, fRhPct := 1.0, fSvpKpa => fSvpKpa_o, fVpdKpa => fVpdKpa_o, bTooDry => bTooDry_o, bCondenseRisk => bCondenseRisk_o, bOk => bOk_o);
END_PROGRAM
