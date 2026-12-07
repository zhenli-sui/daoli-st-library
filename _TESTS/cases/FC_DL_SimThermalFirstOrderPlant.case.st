PROGRAM TC_FC_DL_SimThermalFirstOrderPlant
VAR
    r : BOOL;
    rTnextC_o : REAL;
    rTauS_o : REAL;
    rSteadyC_o : REAL;
    bStable_o : BOOL;
END_VAR
r := FC_DL_SimThermalFirstOrderPlant(rQw := 1.0, rCjk := 1.0, rUawk := 1.0, rTambC := 1.0, rTprevC := 1.0, rDtS := 1.0, rTnextC => rTnextC_o, rTauS => rTauS_o, rSteadyC => rSteadyC_o, bStable => bStable_o);
END_PROGRAM
