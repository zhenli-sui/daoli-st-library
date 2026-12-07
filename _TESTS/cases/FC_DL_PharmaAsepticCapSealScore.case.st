PROGRAM TC_FC_DL_PharmaAsepticCapSealScore
VAR
    r : BOOL;
    rCompressMm_o : REAL;
    rCompressPct_o : REAL;
    bCompressOk_o : BOOL;
    bTorqueOk_o : BOOL;
    bDiaOk_o : BOOL;
    nScore_o : INT;
    bPass_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticCapSealScore(rCapInnerH := 1.0, rFinishH := 1.0, rLinerT := 1.0, rTorqueNm := 1.0, rTorqueMin := 1.0, rTorqueMax := 1.0, rVialDiaMm := 1.0, rDiaNomMm := 1.0, rDiaTolMm := 1.0, rCompressMm => rCompressMm_o, rCompressPct => rCompressPct_o, bCompressOk => bCompressOk_o, bTorqueOk => bTorqueOk_o, bDiaOk => bDiaOk_o, nScore => nScore_o, bPass => bPass_o, bBad => bBad_o);
END_PROGRAM
