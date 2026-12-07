PROGRAM TC_FC_DL_DistTransformerLossTocCalc
VAR
    r : REAL;
    rToc1Yuan_o : REAL;
    rToc2Yuan_o : REAL;
    rDiffYuan_o : REAL;
    nBetter_o : INT;
END_VAR
r := FC_DL_DistTransformerLossTocCalc(rPrice1Yuan := 1.0, rP0W1 := 1.0, rPkW1 := 1.0, rPrice2Yuan := 1.0, rP0W2 := 1.0, rPkW2 := 1.0, rLoadFactor := 1.0, rHoursY := 1.0, rPriceKwh := 1.0, rYears := 1.0, rDiscount := 1.0, rToc1Yuan => rToc1Yuan_o, rToc2Yuan => rToc2Yuan_o, rDiffYuan => rDiffYuan_o, nBetter => nBetter_o);
END_PROGRAM
