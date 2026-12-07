PROGRAM TC_FC_DL_DenitCarbonDoseDemand
VAR
    r : BOOL;
    fNremKgH_o : REAL;
    fCodKgH_o : REAL;
    fDoseKgH_o : REAL;
    fDoseLh_o : REAL;
    bFlowOk_o : BOOL;
    bNeedDose_o : BOOL;
END_VAR
r := FC_DL_DenitCarbonDoseDemand(fQ := 1.0, fNo3In := 1.0, fNo3Out := 1.0, fCnr := 1.0, fCodEq := 1.0, fNremKgH => fNremKgH_o, fCodKgH => fCodKgH_o, fDoseKgH => fDoseKgH_o, fDoseLh => fDoseLh_o, bFlowOk => bFlowOk_o, bNeedDose => bNeedDose_o);
END_PROGRAM
