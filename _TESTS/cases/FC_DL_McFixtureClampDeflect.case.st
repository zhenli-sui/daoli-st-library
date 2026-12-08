PROGRAM TC_FC_DL_McFixtureClampDeflect
VAR
    rForceN : REAL;
    rOverhang : REAL;
    rWidth : REAL;
    rHeight : REAL;
    rEMpa : REAL;
    rTolMm : REAL;
    rDeflMm_o : REAL;
    rTolUsePct_o : REAL;
    bTolSafe_o : BOOL;
END_VAR
FC_DL_McFixtureClampDeflect(rForceN := 3000.0, rOverhang := 60.0, rWidth := 40.0, rHeight := 12.0, rEMpa := 206000.0, rTolMm := 0.05, rDeflMm => rDeflMm_o, rTolUsePct => rTolUsePct_o, bTolSafe => bTolSafe_o);
END_PROGRAM
