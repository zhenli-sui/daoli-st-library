PROGRAM TC_FC_DL_DistProtectionCoordinationCalc
VAR
    r : BOOL;
    rKi_o : REAL;
    rUpPuA_o : REAL;
    rDnPuA_o : REAL;
    rDtS_o : REAL;
    bTimeOk_o : BOOL;
    bCurrentOk_o : BOOL;
    bSelective_o : BOOL;
END_VAR
r := FC_DL_DistProtectionCoordinationCalc(rIpuUpSec := 1.0, rCtUpRatio := 1.0, rIpuDnSec := 1.0, rCtDnRatio := 1.0, rTFaultA := 1.0, rTUpS := 1.0, rTDnS := 1.0, rKMin := 1.0, rTMarginS := 1.0, rKi => rKi_o, rUpPuA => rUpPuA_o, rDnPuA => rDnPuA_o, rDtS => rDtS_o, bTimeOk => bTimeOk_o, bCurrentOk => bCurrentOk_o, bSelective => bSelective_o);
END_PROGRAM
