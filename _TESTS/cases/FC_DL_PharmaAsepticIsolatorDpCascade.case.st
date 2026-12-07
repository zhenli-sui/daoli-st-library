PROGRAM TC_FC_DL_PharmaAsepticIsolatorDpCascade
VAR
    r : BOOL;
    rMarginMin_o : REAL;
    nViolations_o : INT;
    bCascadeOk_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticIsolatorDpCascade(rDpIsoBg := 1.0, rDpFillIso := 1.0, rDpTunnelFill := 1.0, nDirIsoBg := 1, nDirFillIso := 1, nDirTunFill := 1, rMinAbsPa := 1.0, rMaxAbsPa := 1.0, rMarginMin => rMarginMin_o, nViolations => nViolations_o, bCascadeOk => bCascadeOk_o, bBad => bBad_o);
END_PROGRAM
