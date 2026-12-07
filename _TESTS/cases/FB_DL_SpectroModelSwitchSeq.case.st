PROGRAM TC_FB_DL_SpectroModelSwitchSeq
VAR
    u : FB_DL_SpectroModelSwitchSeq;
END_VAR
u(bEnable := TRUE, bSwitchReq := TRUE, bReset := TRUE, nTargetModelId := 1, nCurrentModelId := 1, rStdPred := 1.0, rStdRef := 1.0, rRmsep := 1.0, rRefDev := 1.0, rTempPv := 1.0, rTempBand := 1.0, bCommOk := TRUE);
END_PROGRAM
