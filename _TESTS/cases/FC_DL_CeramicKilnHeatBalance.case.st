PROGRAM TC_FC_DL_CeramicKilnHeatBalance
VAR
    r : BOOL;
    rInKw_o : REAL;
    rUsefulKw_o : REAL;
    rFlueKw_o : REAL;
    rEffPct_o : REAL;
    rUnaccPct_o : REAL;
END_VAR
r := FC_DL_CeramicKilnHeatBalance(rFuelNm3h := 1.0, rLhv := 1.0, rProdKgH := 1.0, rCpProd := 1.0, rTinC := 1.0, rToutC := 1.0, rWaterKgH := 1.0, rFlueKgH := 1.0, rTflueC := 1.0, rWallKw := 1.0, rInKw => rInKw_o, rUsefulKw => rUsefulKw_o, rFlueKw => rFlueKw_o, rEffPct => rEffPct_o, rUnaccPct => rUnaccPct_o);
END_PROGRAM
