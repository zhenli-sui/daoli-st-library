PROGRAM TC_FC_DL_FlotationResidenceTimeCalc
VAR
    r : BOOL;
    fTotalVolM3_o : REAL;
    fResidenceMin_o : REAL;
    bShortTime_o : BOOL;
END_VAR
r := FC_DL_FlotationResidenceTimeCalc(fCellVolM3 := 1.0, nCellCount := 1, fPulpFlowM3h := 1.0, fAirFactor := 1.0, fTimeMinRequired := 1.0, fTotalVolM3 => fTotalVolM3_o, fResidenceMin => fResidenceMin_o, bShortTime => bShortTime_o);
END_PROGRAM
