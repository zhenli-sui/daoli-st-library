PROGRAM TC_FC_DL_TexYarnCountConvert
VAR
    r : BOOL;
    fTex_o : REAL;
    fNm_o : REAL;
    fNe_o : REAL;
    fDen_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_TexYarnCountConvert(fVal := 1.0, nFrom := 1, fTex => fTex_o, fNm => fNm_o, fNe => fNe_o, fDen => fDen_o, bOk => bOk_o);
END_PROGRAM
