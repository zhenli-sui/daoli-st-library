PROGRAM TC_FC_DL_MagSepFieldGradientCalc
VAR
    r : BOOL;
    fForceKnM3_o : REAL;
    fForcePerKg_o : REAL;
    bFineDrag_o : BOOL;
    bFieldMarginal_o : BOOL;
END_VAR
r := FC_DL_MagSepFieldGradientCalc(fFieldKaM := 1.0, fGradKaM2 := 1.0, fChiSi := 1.0, fFeedSizeUm := 1.0, fForceKnM3 => fForceKnM3_o, fForcePerKg => fForcePerKg_o, bFineDrag => bFineDrag_o, bFieldMarginal => bFieldMarginal_o);
END_PROGRAM
