PROGRAM TC_FC_DL_PelletMillDieCompressCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rCompressRatio_o : REAL;
    rDieLinearSpeed_o : REAL;
    rRiskLevel_o : INT;
    bTooDense_o : BOOL;
    rRecommendDia_o : REAL;
END_VAR
r := FC_DL_PelletMillDieCompressCalc(rHoleDia := 1.0, rHoleLength := 1.0, rReliefDia := 1.0, rFeedRate := 1.0, rDieSpeed := 1.0, bValid => bValid_o, rCompressRatio => rCompressRatio_o, rDieLinearSpeed => rDieLinearSpeed_o, rRiskLevel => rRiskLevel_o, bTooDense => bTooDense_o, rRecommendDia => rRecommendDia_o);
END_PROGRAM
