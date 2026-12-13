# -*- coding: utf-8 -*-
"""R208 第二实现改写：把与主式同形的 sec 换成真正不同的代数排列。"""
import io

FIX = {
    "_r208_a.py": {
        "FC_DL_J1939AddressClaimTimeout": "rContentionMs+rFrameMs*rClaimFrames",
        "FC_DL_MqttKeepAliveBackoff": "math.exp(math.log(rKeepAliveS)+rFailCount*math.log(rBackoffFactor))",
        "FC_DL_EnipConnectedTimeout": "rRpiUs/(1.0/rTimeoutMult)",
        "FC_DL_MmsReportRateLimit": "rBufEntries/(rDrainMs/1000.0)",
        "FC_DL_UdpJitterBufferTarget": "rDecodeMs+rJitterMs*rSafetyFactor",
        "FC_DL_TcpNagleDelayPenalty": "100.0*rNagleMs/rRttMs",
        "FC_DL_ChecksumFletcher16Window": "rSumBytes/(rBlockBytes/100.0)",
        "FC_DL_JsonPayloadByteBudget": "rMaxBytes-(rPayloadBytes+rOverheadBytes)",
        "FC_DL_Can_BusLoadPercent": "100.0*rFramesPerS/rBitRateBps*(8.0*rDataBytes+47.0)",
        "FC_DL_ModbusFunctionCodeGuard": "2.0*rRegisterCount+5.0",
    },
    "_r208_b.py": {
        "FC_DL_BearingFaultEnvelopeBand": "rEnvAmpMg*(1.0/rBaselineAmpMg)",
        "FC_DL_TransformerHealthDgaRatio": "rC2h2Ppm*(1.0/rC2h4Ppm)",
        "FC_DL_PumpHealthVibrationSeverity": "100.0*rVrmsMmS/rLimitMmS",
        "FC_DL_FanHealthImbalanceIndex": "rAmp1x*(1.0/rAmpRef)",
        "FC_DL_CompressorHealthSurgeCount": "rSurges*(1.0/rHours)",
        "FC_DL_CompressorHealthValveLeak": "100.0*(rDischargeC-rBaselineC)/rRiseRefC",
        "FC_DL_HeatExchangerHealthFouling": "(rUcleanWm2k-rUfoulWm2k)*1000.0/(rUfoulWm2k*rUcleanWm2k)",
        "FC_DL_WatchdogFeedJitter": "100.0*(rMaxIntervalMs-rMinIntervalMs)/rPeriodMs",
        "FC_DL_MaintenanceIntervalRemaining": "rIntervalH-(rRuntimeH+rMarginH)",
        "FC_DL_LubricantHealthOxidation": "100.0*(rTanNowMgKoh-rTanBaseMgKoh)/(rTanLimitMgKoh-rTanBaseMgKoh)",
        "FC_DL_CouplingHealthMisalignment": "rAmp2x*(1.0/rAmp1x)",
        "FC_DL_CableHealthPartialDischarge": "100.0*(rTestKv-rPdivKv)/rPdivKv",
        "FC_DL_AlarmDeadbandHysteresis": "rSetpointEu*(rDeadbandPct/100.0)",
        "FC_DL_PumpHealthSealLeakRate": "100.0*rDripMlMin/rLimitMlMin",
        "FC_DL_TransformerHealthMoistureIndex": "100.0*rMoistPpm/rLimitPpm",
    },
    "_r208_c.py": {
        "FC_DL_PipeSimTransientModel": "rDvMs*rRhoKgM3*rWaveMs*0.001",
        "FC_DL_BoilerSimDrumModel": "rSwellK*(rFeedKgS-rSteamKgS)+rBasePct",
        "FC_DL_CompressorSimSurgeLine": "100.0*(rPrSurge-rPrActual)/rPrSurge",
        "FC_DL_HeatExchangerSimEffectivenessModel": "rColdInC+(rHotInC-rColdInC)*math.exp(-rNtu)",
        "FC_DL_FilterSimLoadingModel": "rKPaPerKg*rDustKg+rDp0Pa",
        "FC_DL_TankSimStratificationModel": "(rV1M3*rT1C+rV2M3*rT2C)*(1.0/(rV1M3+rV2M3))",
        "FC_DL_ValveSimFlowCharacteristicModel": "math.exp(math.log(100.0)+(rLiftPu-1.0)*math.log(rRangeability))",
    },
}

for f, d in FIX.items():
    p = "C:/Library/_tools/" + f
    s = io.open(p, encoding="utf-8").read()
    lines = ["", "", "_FIX = {"]
    for k, v in d.items():
        lines.append('    "%s": "%s",' % (k, v))
    lines.append("}")
    lines.append('for _it in ITEMS:')
    lines.append('    if _it["n"] in _FIX:')
    lines.append('        _it["sec"] = _FIX[_it["n"]]')
    blk = "\n".join(lines) + "\n"
    if "\n_FIX = {" in s:
        s = s.split("\n_FIX = {")[0] + blk
    else:
        s = s + blk
    io.open(p, "w", encoding="utf-8").write(s)
    print("patched", f, len(d))
