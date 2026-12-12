# -*- coding: utf-8 -*-
"""R179 批四：虚拟场景路径（C）20 件 —— 食品制药 8、物流 6、包装 6。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

B = []
A = B.append
P = "DL_Process"
D = "DL_Device"

A(S("FC_DL_SterilizerF0Calc", P, "湿热灭菌 F0 值计算",
    "F0 = Δt·10^((T-121)/10)；121 ℃ 为基准，每升 10 ℃ 效力 ×10。",
    "rTemp_C,REAL;rDt_s,REAL;rF0Min,REAL",
    "rF0Delta,REAL;rRate,REAL;bPass,BOOL;bOk,BOOL",
    "fRate,REAL",
    """    rF0Delta := 0.0;
    rRate := 0.0;
    bPass := FALSE;
    bOk := FALSE;
    IF (rTemp_C < 100.0) OR (rTemp_C > 140.0) THEN
        bOk := FALSE;                             // 温度越界：灭菌段不可能
        RETURN;
    END_IF;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        bOk := FALSE;                             // 采样步长越界（>60 s 积分失真）
        RETURN;
    END_IF;
    IF rF0Min <= 0.0 THEN
        bOk := FALSE;                             // 工艺下限缺失
        RETURN;
    END_IF;
    fRate := EXPT(10.0, (rTemp_C - 121.0) / 10.0);   // 相对 121 ℃ 的效力
    rRate := fRate;
    rF0Delta := rDt_s / 60.0 * fRate;             // 本步贡献（min）
    bPass := rF0Delta >= rF0Min;
    bOk := TRUE;""",
    sid="VS-F0-41",
    accept=["121 ℃、Δt=12 s、下限 15 → 12/60×1=0.2，单步不达标（须整段累加）"]))

A(S("FC_DL_FermenterKlaEst", P, "发酵罐体积传氧系数 KLa 估算",
    "稳态动态法：KLa = OUR / (C* - CL)；OUR 由尾气氧平衡反算。",
    "rOur_mmolLh,REAL;rCsat_mgL,REAL;rCl_mgL,REAL;rTemp_C,REAL",
    "rKla_perh,REAL;rDriving_mgL,REAL;bOk,BOOL",
    "fDrive,REAL",
    """    rKla_perh := 0.0;
    rDriving_mgL := 0.0;
    bOk := FALSE;
    IF rOur_mmolLh <= 0.0 THEN
        bOk := FALSE;                             // 摄氧率为零：菌体未生长或尾气分析失效
        RETURN;
    END_IF;
    fDrive := rCsat_mgL - rCl_mgL;                // 传氧推动力
    rDriving_mgL := fDrive;
    IF fDrive <= 0.05 * rCsat_mgL THEN
        bOk := FALSE;                             // 推动力过小：KLa 计算放大误差
        RETURN;
    END_IF;
    IF (rTemp_C < 15.0) OR (rTemp_C > 45.0) THEN
        bOk := FALSE;                             // 温度越界
        RETURN;
    END_IF;
    (* OUR 单位 mmol/(L·h) 乘以氧 32 mg/mmol 换算为 mg/(L·h) *)
    rKla_perh := LIMIT(0.0, rOur_mmolLh * 32.0 / fDrive, 2000.0);
    bOk := TRUE;""",
    sid="VS-KLA-42",
    accept=["OUR=60 mmol/(L·h)、C*=7.5、CL=3.0 → 驱动 4.5、KLa=426.7 /h"]))

A(S("FC_DL_CentrifugeSepFactorCalc", P, "离心机分离因数计算",
    "Fr = ω²r/g = (2πn/60)²·r/9.81；Fr 越高分离越彻底但剪切损伤越大。",
    "rSpeed_rpm,REAL;rRadius_m,REAL;rFrMax,REAL",
    "rFr,REAL;bOver,BOOL;bOk,BOOL",
    "fW,REAL;fFr",
    """    rFr := 0.0;
    bOver := FALSE;
    bOk := FALSE;
    IF (rSpeed_rpm <= 0.0) OR (rSpeed_rpm > 30000.0) THEN
        bOk := FALSE;                             // 转速越界
        RETURN;
    END_IF;
    IF (rRadius_m <= 0.0) OR (rRadius_m > 2.0) THEN
        bOk := FALSE;                             // 半径越界
        RETURN;
    END_IF;
    IF rFrMax <= 0.0 THEN
        bOk := FALSE;                             // 设备允许上限缺失
        RETURN;
    END_IF;
    fW := 2.0 * 3.14159265 * rSpeed_rpm / 60.0;   // 角速度 rad/s
    fFr := fW * fW * rRadius_m / 9.81;            // 分离因数
    rFr := fFr;
    bOver := fFr > rFrMax;                        // 超设备允许值
    bOk := TRUE;""",
    sid="VS-CFG-43",
    accept=["3000 rpm、r=0.25 m、上限 2000 → ω=314.16、Fr=2516，bOver=TRUE"]))

A(S("FC_DL_SprayDryOutletMoistCalc", P, "喷雾干燥出口含水率推算",
    "按出口空气湿含量与物料平衡：X = Ws/(Wp-Ws)×100%，Ws 由风量与进出口焓差反算。",
    "rInlet_C,REAL;rOutlet_C,REAL;rAirflow_kgh,REAL;rFeed_kgh,REAL;rFeedSolid_pct,REAL",
    "rMoist_pct,REAL;rEvap_kgh,REAL;bOk,BOOL",
    "fEvap,REAL;fSolid,REAL",
    """    rMoist_pct := 0.0;
    rEvap_kgh := 0.0;
    bOk := FALSE;
    IF (rAirflow_kgh <= 0.0) OR (rFeed_kgh <= 0.0) THEN
        bOk := FALSE;                             // 风量或进料为零
        RETURN;
    END_IF;
    IF rInlet_C <= rOutlet_C THEN
        bOk := FALSE;                             // 入口不高于出口：测温接反或无加热
        RETURN;
    END_IF;
    IF (rFeedSolid_pct <= 0.0) OR (rFeedSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 进料含固率越界
        RETURN;
    END_IF;
    (* 蒸发量按空气显热全部用于汽化潜热（2257 kJ/kg）近似，空气 cp 取 1.005 *)
    fEvap := rAirflow_kgh * 1.005 * (rInlet_C - rOutlet_C) / 2257.0;
    rEvap_kgh := fEvap;
    fSolid := rFeed_kgh * rFeedSolid_pct / 100.0; // 干固体量
    IF (rFeed_kgh - fEvap) <= 0.0 THEN
        bOk := FALSE;                             // 蒸发量超过进料：能量/物料不平衡
        RETURN;
    END_IF;
    rMoist_pct := LIMIT(0.0, 100.0 * (1.0 - fSolid / (rFeed_kgh - fEvap)), 100.0);
    bOk := TRUE;""",
    sid="VS-SDR-44",
    accept=["进风 180、出风 90、风量 5000 kg/h、进料 1000 kg/h@40% → 蒸发 200.4、含水率 0.07%（过干）"]))

A(S("FC_DL_TabletHardnessPressCalc", P, "压片硬度与压力关系换算",
    "硬度 ≈ k·F/A 的经验线性段；超出线性段即过压（裂片）。",
    "rForce_kN,REAL;rArea_mm2,REAL;rK,REAL;rHardMin_kp,REAL;rHardMax_kp,REAL",
    "rHardness_kp,REAL;rStress_MPa,REAL;bLow,BOOL;bHigh,BOOL;bOk,BOOL",
    "fStress,REAL;fH,REAL",
    """    rHardness_kp := 0.0;
    rStress_MPa := 0.0;
    bLow := FALSE;
    bHigh := FALSE;
    bOk := FALSE;
    IF (rArea_mm2 <= 0.0) OR (rForce_kN <= 0.0) THEN
        bOk := FALSE;                             // 冲模面积或压力缺失
        RETURN;
    END_IF;
    IF rK <= 0.0 THEN
        bOk := FALSE;                             // 经验系数未标定
        RETURN;
    END_IF;
    fStress := rForce_kN * 1000.0 / rArea_mm2;    // N/mm2 = MPa
    rStress_MPa := fStress;
    fH := rK * fStress;                           // 线性段换算
    rHardness_kp := fH;
    bLow := fH < rHardMin_kp;
    bHigh := fH > rHardMax_kp;
    IF (rHardMin_kp <= 0.0) OR (rHardMax_kp <= rHardMin_kp) THEN
        bLow := FALSE;
        bHigh := FALSE;                           // 限值非法不判定
    END_IF;
    bOk := TRUE;""",
    sid="VS-TAB-45",
    accept=["压力 10 kN、面积 50 mm2、k=0.25 → 应力 200 MPa、硬度 50 kp"]))

A(S("FC_DL_LyophilSublimationEndChk", P, "冻干升华终点判定",
    "压升试验：关阀 30 s 压升 <0.02 mbar 判升华结束；同时搁板温度与制品温度差 <2 K。",
    "rPressRise_mbar,REAL;rShelf_C,REAL;rProduct_C,REAL;rRiseLimit_mbar",
    "bEnd,BOOL;rDT_K,REAL;bOk,BOOL",
    "fDT,REAL",
    """    bEnd := FALSE;
    rDT_K := 0.0;
    bOk := FALSE;
    IF rRiseLimit_mbar <= 0.0 THEN
        bOk := FALSE;                             // 压升限值缺失
        RETURN;
    END_IF;
    IF rPressRise_mbar < 0.0 THEN
        bOk := FALSE;                             // 压升为负：真空计漂移
        RETURN;
    END_IF;
    fDT := rShelf_C - rProduct_C;                 // 搁板与制品温差
    rDT_K := fDT;
    IF fDT < 0.0 THEN
        bOk := FALSE;                             // 制品高于搁板：无热量输入，不可能在升华
        RETURN;
    END_IF;
    bEnd := (rPressRise_mbar < rRiseLimit_mbar) AND (fDT < 2.0);
    bOk := TRUE;""",
    sid="VS-LYO-46",
    accept=["压升 0.01 mbar、限值 0.02、搁板 -20、制品 -21.5 → 温差 1.5、bEnd=TRUE"]))

A(S("FC_DL_BrewDiacetylRestChk", P, "啤酒双乙酰还原终点判定",
    "双乙酰 <0.10 mg/L 且连降 3 次方可降温，否则还原不足导致成品返味。",
    "rDiacetyl_mgL,REAL;rPrev_mgL,REAL;rTrendCnt,INT;rLimit_mgL",
    "bDone,BOOL;rDrop_mgL,REAL;bOk,BOOL",
    "fDrop,REAL",
    """    bDone := FALSE;
    rDrop_mgL := 0.0;
    bOk := FALSE;
    IF rLimit_mgL <= 0.0 THEN
        bOk := FALSE;                             // 限值缺失
        RETURN;
    END_IF;
    IF (rDiacetyl_mgL < 0.0) OR (rDiacetyl_mgL > 5.0) THEN
        bOk := FALSE;                             // 浓度越界：分析仪异常
        RETURN;
    END_IF;
    fDrop := rPrev_mgL - rDiacetyl_mgL;           // 相邻两次降幅
    rDrop_mgL := fDrop;
    IF rTrendCnt < 0 THEN
        bOk := FALSE;                             // 计数为负：逻辑错
        RETURN;
    END_IF;
    bDone := (rDiacetyl_mgL < rLimit_mgL) AND (fDrop > 0.0) AND (rTrendCnt >= 3);
    bOk := TRUE;""",
    sid="VS-BRW-47",
    accept=["当前 0.08、上次 0.11、连降 3 次、限值 0.10 → bDone=TRUE"]))

A(S("FC_DL_UhtHoldingTubeCalc", P, "UHT 保温管长度校核",
    "L = v·t；v = Q/A。保温时间不足即杀菌不彻底，过长则营养损失。",
    "rFlow_m3h,REAL;rTubeDia_m,REAL;rHold_s,REAL;rHoldMin_s,REAL",
    "rLength_m,REAL;rVel_ms,REAL;bShort,BOOL;bOk,BOOL",
    "fA,REAL;fV,REAL",
    """    rLength_m := 0.0;
    rVel_ms := 0.0;
    bShort := FALSE;
    bOk := FALSE;
    IF (rTubeDia_m <= 0.0) OR (rFlow_m3h <= 0.0) THEN
        bOk := FALSE;                             // 管径或流量为零
        RETURN;
    END_IF;
    IF (rHold_s <= 0.0) OR (rHoldMin_s <= 0.0) THEN
        bOk := FALSE;                             // 保温时间缺失
        RETURN;
    END_IF;
    fA := 3.14159265 * rTubeDia_m * rTubeDia_m / 4.0;
    fV := (rFlow_m3h / 3600.0) / fA;              // 流速 m/s
    rVel_ms := fV;
    rLength_m := fV * rHold_s;                    // 所需管长
    bShort := rHold_s < rHoldMin_s;               // 保温时间不足
    bOk := TRUE;""",
    sid="VS-UHT-48",
    accept=["流量 5 m3/h、管径 0.032 m、保温 4 s、下限 4 s → A=8.04e-4、v=1.727 m/s、L=6.9 m"]))

A(S("FC_DL_AsrsStackerCapacityCalc", D, "立体库堆垛机出入库能力",
    "单次循环时间 = 2·(max(水平/速度, 垂直/速度) + 货叉时间)；能力 = 3600/T。",
    "rDistX_m,REAL;rDistY_m,REAL;rVx_ms,REAL;rVy_ms,REAL;rFork_s,REAL",
    "rCycle_s,REAL;rCap_perh,REAL;bOk,BOOL",
    "fTx,REAL;fTy,REAL;fT,REAL",
    """    rCycle_s := 0.0;
    rCap_perh := 0.0;
    bOk := FALSE;
    IF (rVx_ms <= 0.0) OR (rVy_ms <= 0.0) THEN
        bOk := FALSE;                             // 速度参数缺失
        RETURN;
    END_IF;
    IF (rDistX_m < 0.0) OR (rDistY_m < 0.0) OR (rFork_s < 0.0) THEN
        bOk := FALSE;                             // 距离或货叉时间负值
        RETURN;
    END_IF;
    fTx := rDistX_m / rVx_ms;                     // 水平走行时间
    fTy := rDistY_m / rVy_ms;                     // 垂直升降时间
    fT := 2.0 * MAX(fTx, fTy) + 2.0 * rFork_s;    // 复合运动取大值（不同时完成则取大）
    IF fT <= 0.0 THEN
        bOk := FALSE;                             // 循环时间为零：参数无效
        RETURN;
    END_IF;
    rCycle_s := fT;
    rCap_perh := 3600.0 / fT;                     // 理论能力 次/h
    bOk := TRUE;""",
    sid="VS-ASRS-49",
    accept=["X 40 m@2 m/s、Y 12 m@0.8 m/s、货叉 4 s → T=2×20+8=48 s、能力 75 次/h"]))

A(S("FC_DL_AgvBatterySwapChk", D, "AGV 续航与充电时机判定",
    "可行驶时间 = 剩余电量×容量/(平均电流·电压)；低于回程余量即须充电。",
    "rSoc_pct,REAL;rCapacity_Ah,REAL;rVolt_V,REAL;rAvgCurrent_A,REAL;rReserve_pct,REAL",
    "rRemain_h,REAL;bNeedCharge,BOOL;bOk,BOOL",
    "fEnergy,REAL",
    """    rRemain_h := 0.0;
    bNeedCharge := FALSE;
    bOk := FALSE;
    IF (rSoc_pct < 0.0) OR (rSoc_pct > 100.0) THEN
        bOk := FALSE;                             // SOC 越界
        RETURN;
    END_IF;
    IF (rCapacity_Ah <= 0.0) OR (rAvgCurrent_A <= 0.0) THEN
        bOk := FALSE;                             // 容量或电流为零：不能估续航
        RETURN;
    END_IF;
    IF rReserve_pct < 0.0 THEN
        bOk := FALSE;                             // 回程余量缺失
        RETURN;
    END_IF;
    fEnergy := rSoc_pct / 100.0 * rCapacity_Ah / rAvgCurrent_A;   // 可用小时数
    rRemain_h := fEnergy;
    bNeedCharge := rSoc_pct <= rReserve_pct;
    bOk := TRUE;""",
    sid="VS-AGV-50",
    accept=["SOC 35%、容量 60 Ah、电流 18 A、余量 25% → 1.17 h，bNeedCharge=FALSE"]))

A(S("FC_DL_CrossbeltSorterBalanceCalc", D, "交叉带分拣机格口流量平衡",
    "各格口流量占比与容量占比偏差 >20% 即需重新分配，防爆仓。",
    "rChuteCount,INT;rTotal_pcs_h,REAL;rMaxChute_pcs_h,REAL;rImbalance_pct",
    "rPerChute_pcs_h,REAL;rUtil_pct,REAL;bUnbalance,BOOL;bOk,BOOL",
    "fPer,REAL;fUtil",
    """    rPerChute_pcs_h := 0.0;
    rUtil_pct := 0.0;
    bUnbalance := FALSE;
    bOk := FALSE;
    IF rChuteCount <= 0 THEN
        bOk := FALSE;                             // 格口数为零
        RETURN;
    END_IF;
    IF (rTotal_pcs_h <= 0.0) OR (rMaxChute_pcs_h <= 0.0) THEN
        bOk := FALSE;                             // 流量或格口容量缺失
        RETURN;
    END_IF;
    fPer := rTotal_pcs_h / INT_TO_REAL(rChuteCount);   // 平均每格口
    rPerChute_pcs_h := fPer;
    fUtil := 100.0 * fPer / rMaxChute_pcs_h;
    rUtil_pct := fUtil;
    bUnbalance := (fUtil > 100.0) OR (fUtil > (100.0 + rImbalance_pct));
    bOk := TRUE;""",
    sid="VS-SORT-51",
    accept=["20 格口、总量 12000 件/h、单口上限 700、允差 20 → 600/口、利用率 85.7%，平衡"]))

A(S("FC_DL_QuayCraneCycleCalc", D, "岸桥单箱循环时间与效率",
    "T = 起升 + 小车 + 下降 + 开闭锁；台时效率 = 3600/T×利用率。",
    "rLift_m,REAL;rLiftV_ms,REAL;rTrolley_m,REAL;rTrolleyV_ms,REAL;rLock_s,REAL;rUtil",
    "rCycle_s,REAL;rMovesPerh,REAL;bOk,BOOL",
    "fT1,REAL;fT2,REAL;fT",
    """    rCycle_s := 0.0;
    rMovesPerh := 0.0;
    bOk := FALSE;
    IF (rLiftV_ms <= 0.0) OR (rTrolleyV_ms <= 0.0) THEN
        bOk := FALSE;                             // 速度参数缺失
        RETURN;
    END_IF;
    IF (rLift_m < 0.0) OR (rTrolley_m < 0.0) OR (rLock_s < 0.0) THEN
        bOk := FALSE;                             // 几何或锁时负值
        RETURN;
    END_IF;
    IF (rUtil <= 0.0) OR (rUtil > 1.0) THEN
        bOk := FALSE;                             // 利用率越界（0~1）
        RETURN;
    END_IF;
    fT1 := 2.0 * rLift_m / rLiftV_ms;             // 起升 + 下降
    fT2 := 2.0 * rTrolley_m / rTrolleyV_ms;       // 小车往返
    fT := fT1 + fT2 + 2.0 * rLock_s;              // 一个循环
    rCycle_s := fT;
    rMovesPerh := 3600.0 / fT * rUtil;
    bOk := TRUE;""",
    sid="VS-QC-52",
    accept=["升 30 m@1.5、小车 40 m@3.0、锁 8 s、利用率 0.8 → T=40+26.7+16=82.7 s、34.8 箱/h"]))

A(S("FC_DL_ReeferCoolDemandCalc", D, "冷藏箱制冷量需求",
    "Q = UA·ΔT + 呼吸热 + 开门热；UA 由箱体传热系数与表面积给出。",
    "rUa_WK,REAL;rAmbient_C,REAL;rSet_C,REAL;rResp_W,REAL;rDoor_W,REAL",
    "rQtotal_W,REAL;rTrans_W,REAL;bOver,BOOL;bOk,BOOL",
    "fTr,REAL",
    """    rQtotal_W := 0.0;
    rTrans_W := 0.0;
    bOver := FALSE;
    bOk := FALSE;
    IF rUa_WK <= 0.0 THEN
        bOk := FALSE;                             // 传热系数缺失
        RETURN;
    END_IF;
    IF rAmbient_C <= rSet_C THEN
        bOk := FALSE;                             // 环境不高于设定：无需制冷（可能工况错）
        RETURN;
    END_IF;
    IF (rResp_W < 0.0) OR (rDoor_W < 0.0) THEN
        bOk := FALSE;                             // 附加热为负：参数错
        RETURN;
    END_IF;
    fTr := rUa_WK * (rAmbient_C - rSet_C);        // 传热负荷 W
    rTrans_W := fTr;
    rQtotal_W := fTr + rResp_W + rDoor_W;
    bOver := rQtotal_W > 8000.0;                  // 40 尺箱常见额定制冷量上限附近
    bOk := TRUE;""",
    sid="VS-RFR-53",
    accept=["UA=45 W/K、35→-18 ℃、呼吸 300、开门 500 → 2385+800=3185 W"]))

A(S("FC_DL_PalletPatternUtilCalc", D, "码垛图案面积利用率",
    "利用率 = 箱底面积×每层箱数 / 托盘面积；<85% 建议换图案。",
    "rCaseL_mm,REAL;rCaseW_mm,REAL;rCasePerLayer,INT;rPalletL_mm,REAL;rPalletW_mm,REAL",
    "rUtil_pct,REAL;bLow,BOOL;bOk,BOOL",
    "fCase,REAL;fPallet,REAL",
    """    rUtil_pct := 0.0;
    bLow := FALSE;
    bOk := FALSE;
    IF (rCaseL_mm <= 0.0) OR (rCaseW_mm <= 0.0) THEN
        bOk := FALSE;                             // 箱体尺寸缺失
        RETURN;
    END_IF;
    IF (rPalletL_mm <= 0.0) OR (rPalletW_mm <= 0.0) THEN
        bOk := FALSE;                             // 托盘尺寸缺失
        RETURN;
    END_IF;
    IF rCasePerLayer <= 0 THEN
        bOk := FALSE;                             // 每层箱数为零：无法码垛
        RETURN;
    END_IF;
    fCase := rCaseL_mm * rCaseW_mm * INT_TO_REAL(rCasePerLayer);
    fPallet := rPalletL_mm * rPalletW_mm;
    IF fPallet <= 0.0 THEN
        bOk := FALSE;                             // 除零保护
        RETURN;
    END_IF;
    rUtil_pct := LIMIT(0.0, 100.0 * fCase / fPallet, 150.0);
    bLow := rUtil_pct < 85.0;
    bOk := TRUE;""",
    sid="VS-PLT-54",
    accept=["箱 400×300、每层 12、托盘 1200×1000 → 利用率 120%（越界应告警）"]))

A(S("FC_DL_ShrinkFilmTensionCalc", D, "缠膜张力与层数计算",
    "所需层数 n = 稳定系数·重量/(摩擦系数·膜宽·预拉伸力)；张力由膜卷制动扭矩换算。",
    "rLoad_kg,REAL;rFriction,REAL;rFilmWidth_mm,REAL;rPreStretch_N,REAL;rSafety,REAL",
    "rLayers,REAL;rTension_N,REAL;bOk,BOOL",
    "fL,REAL",
    """    rLayers := 0.0;
    rTension_N := 0.0;
    bOk := FALSE;
    IF (rFriction <= 0.0) OR (rFriction > 1.0) THEN
        bOk := FALSE;                             // 摩擦系数越界
        RETURN;
    END_IF;
    IF (rFilmWidth_mm <= 0.0) OR (rPreStretch_N <= 0.0) THEN
        bOk := FALSE;                             // 膜宽或预拉伸力缺失
        RETURN;
    END_IF;
    IF (rLoad_kg <= 0.0) OR (rSafety <= 0.0) THEN
        bOk := FALSE;                             // 载荷或安全系数缺失
        RETURN;
    END_IF;
    (* 单层可提供的抗滑力 = μ·F·b，需 ≥ 安全系数×重量 *)
    fL := rSafety * rLoad_kg * 9.81 / (rFriction * rPreStretch_N * (rFilmWidth_mm / 1000.0));
    rLayers := LIMIT(1.0, fL, 40.0);              // 工程上限 40 层
    rTension_N := rPreStretch_N;
    bOk := TRUE;""",
    sid="VS-WRAP-55"))

A(S("FC_DL_CartonCompressionChk", D, "纸箱抗压强度校核",
    "McCee 公式 P = 5.87·ECT·√(h·Z)，h 纸板厚度、Z 周长；堆码载荷须留安全系数 3。",
    "rEct_kNm,REAL;rThick_mm,REAL;rPerimeter_mm,REAL;rStackLoad_N,REAL",
    "rBct_N,REAL;rSafety,REAL;bPass,BOOL;bOk,BOOL",
    "fBct,REAL",
    """    rBct_N := 0.0;
    rSafety := 0.0;
    bPass := FALSE;
    bOk := FALSE;
    IF (rEct_kNm <= 0.0) OR (rThick_mm <= 0.0) OR (rPerimeter_mm <= 0.0) THEN
        bOk := FALSE;                             // 纸板参数缺失
        RETURN;
    END_IF;
    IF rStackLoad_N <= 0.0 THEN
        bOk := FALSE;                             // 堆码载荷为零：无意义
        RETURN;
    END_IF;
    (* McCee：P(N) = 5.87 × ECT(kN/m) × √(厚度mm × 周长mm) *)
    fBct := 5.87 * rEct_kNm * SQRT(rThick_mm * rPerimeter_mm);
    rBct_N := fBct;
    rSafety := fBct / rStackLoad_N;
    bPass := rSafety >= 3.0;                      // 仓储堆码安全系数 3
    bOk := TRUE;""",
    sid="VS-CTN-56",
    accept=["ECT 7 kN/m、厚 4 mm、周长 1600 mm、堆码 1200 N → BCT 1243 N、安全系数 1.04，不合格"]))

A(S("FC_DL_LabelerRegisterChk", D, "贴标套准偏差判定",
    "套准偏差 = |实际位置 - 目标位置|；超 ±1.5 mm 判不合格，连续 3 件即停机。",
    "rActual_mm,REAL;rTarget_mm,REAL;rTolMm,REAL;rConsecFail,INT",
    "rDev_mm,REAL;bFail,BOOL;bStop,BOOL;bOk,BOOL",
    "fDev,REAL",
    """    rDev_mm := 0.0;
    bFail := FALSE;
    bStop := FALSE;
    bOk := FALSE;
    IF rTolMm <= 0.0 THEN
        bOk := FALSE;                             // 公差缺失
        RETURN;
    END_IF;
    IF (rActual_mm < -100.0) OR (rActual_mm > 100.0) THEN
        bOk := FALSE;                             // 位置越界：编码器丢步
        RETURN;
    END_IF;
    fDev := rActual_mm - rTarget_mm;              // 带符号偏差
    rDev_mm := fDev;
    bFail := ABS(fDev) > rTolMm;
    bStop := bFail AND (rConsecFail >= 3);        // 连续 3 件超差停机
    bOk := TRUE;""",
    sid="VS-LBL-57",
    accept=["实际 52.1、目标 50、公差 1.5、连续 3 → 偏差 2.1、bFail=TRUE、bStop=TRUE"]))

A(S("FC_DL_FillerLevelConsistChk", D, "灌装液位一致性判定",
    "按样本均值与极差算 Cp/Cpk；Cpk<1.33 判过程能力不足。",
    "rMean_mL,REAL;rStd_mL,REAL;rLsl_mL,REAL;rUsl_mL,REAL",
    "rCp,REAL;rCpk,REAL;bCapable,BOOL;bOk,BOOL",
    "fCp,REAL;fCpk,REAL",
    """    rCp := 0.0;
    rCpk := 0.0;
    bCapable := FALSE;
    bOk := FALSE;
    IF rStd_mL <= 0.0 THEN
        bOk := FALSE;                             // 标准差为零：样本不足或全同（可疑）
        RETURN;
    END_IF;
    IF rUsl_mL <= rLsl_mL THEN
        bOk := FALSE;                             // 规格上下限倒置
        RETURN;
    END_IF;
    fCp := (rUsl_mL - rLsl_mL) / (6.0 * rStd_mL);
    fCpk := MIN((rUsl_mL - rMean_mL), (rMean_mL - rLsl_mL)) / (3.0 * rStd_mL);
    rCp := fCp;
    rCpk := fCpk;
    bCapable := fCpk >= 1.33;
    bOk := TRUE;""",
    sid="VS-FIL-58",
    accept=["均值 500、σ 1.2、LSL 495、USL 505 → Cp 1.39、Cpk 1.39，能力充足"]))

A(S("FC_DL_CapperTorqueCalc", D, "旋盖扭矩设定与校核",
    "所需扭矩 T = k·D·F；按密封圈压缩量反算轴向力，再折算扭矩。",
    "rSealForce_N,REAL;rThreadDia_mm,REAL;rKFactor,REAL;rTmin_Nm,REAL;rTmax_Nm,REAL",
    "rTorque_Nm,REAL;bLow,BOOL;bHigh,BOOL;bOk,BOOL",
    "fT,REAL",
    """    rTorque_Nm := 0.0;
    bLow := FALSE;
    bHigh := FALSE;
    bOk := FALSE;
    IF (rSealForce_N <= 0.0) OR (rThreadDia_mm <= 0.0) THEN
        bOk := FALSE;                             // 密封力或螺纹直径缺失
        RETURN;
    END_IF;
    IF (rKFactor <= 0.0) OR (rKFactor > 0.5) THEN
        bOk := FALSE;                             // 扭矩系数越界（典型 0.15~0.25）
        RETURN;
    END_IF;
    fT := rKFactor * rSealForce_N * (rThreadDia_mm / 1000.0);   // N·m
    rTorque_Nm := fT;
    IF (rTmin_Nm > 0.0) AND (rTmax_Nm > rTmin_Nm) THEN
        bLow := fT < rTmin_Nm;
        bHigh := fT > rTmax_Nm;
    END_IF;
    bOk := TRUE;""",
    sid="VS-CAP-59",
    accept=["密封力 200 N、螺纹 38 mm、k=0.2 → 1.52 N·m"]))

A(S("FC_DL_ColdChainMktCalc", D, "冷链温度断裂 MKT 计算",
    "MKT = ΔH/R / ln(Σ exp(-ΔH/(R·Ti))/n)；用于等效评价温度波动对品质的损伤。",
    "rTemp1_C,REAL;rTemp2_C,REAL;rTemp3_C,REAL;rMktMax_C,REAL",
    "rMkt_C,REAL;bExcursion,BOOL;bOk,BOOL",
    "fS1,REAL;fS2,REAL;fS3,REAL;fSum,REAL",
    """    rMkt_C := 0.0;
    bExcursion := FALSE;
    bOk := FALSE;
    IF (rTemp1_C < -60.0) OR (rTemp1_C > 40.0) OR (rTemp2_C < -60.0) OR (rTemp2_C > 40.0) OR (rTemp3_C < -60.0) OR (rTemp3_C > 40.0) THEN
        bOk := FALSE;                             // 任一温度越界：记录仪异常
        RETURN;
    END_IF;
    IF rMktMax_C <= -60.0 THEN
        bOk := FALSE;                             // MKT 限值缺失
        RETURN;
    END_IF;
    (* Ea/R 取 8616 K（-20 ℃ 区典型活化能）；三样本等权 *)
    fS1 := EXP(-8616.0 / (rTemp1_C + 273.15));
    fS2 := EXP(-8616.0 / (rTemp2_C + 273.15));
    fS3 := EXP(-8616.0 / (rTemp3_C + 273.15));
    fSum := (fS1 + fS2 + fS3) / 3.0;
    IF fSum <= 0.0 THEN
        bOk := FALSE;                             // 求和为零：温度输入异常
        RETURN;
    END_IF;
    rMkt_C := 8616.0 / (-LN(fSum)) - 273.15;      // 反解等效温度
    bExcursion := rMkt_C > rMktMax_C;
    bOk := TRUE;""",
    sid="VS-MKT-60"))

if __name__ == "__main__":
    for i, it in enumerate(B, 1):
        emit(it, "R179", i)
    print("batch4 落盘 %d 件" % len(B))
