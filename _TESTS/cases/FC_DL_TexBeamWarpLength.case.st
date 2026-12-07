PROGRAM TC_FC_DL_TexBeamWarpLength
VAR
    r : BOOL;
    fLenByMass_o : REAL;
    fLenByVolume_o : REAL;
    fLenAllow_o : REAL;
    bVolumeLimited_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_TexBeamWarpLength(fYarnMassKg := 1.0, nEnds := 1, fTex := 1.0, fBeamWidthMm := 1.0, fMaxDiaMm := 1.0, fCoreDiaMm := 1.0, fDensityGCm3 := 1.0, fLenByMass => fLenByMass_o, fLenByVolume => fLenByVolume_o, fLenAllow => fLenAllow_o, bVolumeLimited => bVolumeLimited_o, bOk => bOk_o);
END_PROGRAM
