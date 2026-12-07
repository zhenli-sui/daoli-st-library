PROGRAM TC_FC_DL_PharmaCoatingWeightGain
VAR
    r : BOOL;
    rGainPct_o : REAL;
    rDevPct_o : REAL;
    rSolidUsedKg_o : REAL;
    rCoatedMassKg_o : REAL;
    bPass_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaCoatingWeightGain(rCoreW := 1.0, rCoatedW := 1.0, rTargetPct := 1.0, rTolPct := 1.0, rPieces := 1.0, rSolidPct := 1.0, rGainPct => rGainPct_o, rDevPct => rDevPct_o, rSolidUsedKg => rSolidUsedKg_o, rCoatedMassKg => rCoatedMassKg_o, bPass => bPass_o, bValid => bValid_o);
END_PROGRAM
