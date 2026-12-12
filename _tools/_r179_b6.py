# -*- coding: utf-8 -*-
"""R179 批六：AUTHOR 主线 17 件 —— 控制算法 / 诊断 / 功能安全 / 批处理。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

B = []
A = B.append
C = "DL_Algo"
DG = "DL_Diag"
M = "DL_Motion"

A(S("FC_DL_PidBumplessTransferCalc", C, "PID 无扰切换与抗饱和",
    "自动/手动切换时把积分项预置为 u - Kp·e - Kd·de，保证输出连续；输出饱和时停止积分。",
    "rErr,REAL;rErrPrev,REAL;rKp,REAL;rKi,REAL;rKd,REAL;rDt_s,REAL;rUprev,REAL;rUmin,REAL;rUmax,REAL;bAuto,BOOL",
    "rOut,REAL;rInteg,REAL;bSatHi,BOOL;bSatLo,BOOL;bOk,BOOL",
    "fP,REAL;fD,REAL;fI,REAL;fU,REAL;fDeriv,REAL",
    """    rOut := rUprev;                               // 默认保持上一拍，切换不出跳变
    rInteg := 0.0;
    bSatHi := FALSE;
    bSatLo := FALSE;
    bOk := FALSE;
    IF rDt_s <= 0.0 THEN
        bOk := FALSE;                             // 时间步非正：不积分（防反向积分）
        RETURN;
    END_IF;
    IF rUmax <= rUmin THEN
        bOk := FALSE;                             // 上下限倒置
        RETURN;
    END_IF;
    IF (rKp < 0.0) OR (rKi < 0.0) OR (rKd < 0.0) THEN
        bOk := FALSE;                             // 增益为负：正作用应改符号而非负增益
        RETURN;
    END_IF;
    fP := rKp * rErr;                             // 比例项
    fDeriv := (rErr - rErrPrev) / rDt_s;          // 微分先行（对本拍误差差分的简化）
    fD := rKd * fDeriv;                           // 微分项
    IF NOT bAuto THEN
        rInteg := rUprev - fP - fD;                // 手动态反算积分，实现无扰
        rOut := LIMIT(rUmin, rUprev, rUmax);
        bOk := TRUE;
        RETURN;
    END_IF;
    fI := rUprev - fP - fD;                       // 由上一拍输出反推积分状态
    fU := fI + fP + fD;                           // 本拍未限幅输出
    IF fU >= rUmax THEN
        bSatHi := TRUE;
        rOut := rUmax;
        rInteg := fI;                             // 饱和：积分冻结（抗饱和）
        bOk := TRUE;
        RETURN;
    END_IF;
    IF fU <= rUmin THEN
        bSatLo := TRUE;
        rOut := rUmin;
        rInteg := fI;
        bOk := TRUE;
        RETURN;
    END_IF;
    fI := fI + rKi * rErr * rDt_s;                // 未饱和才积分
    rInteg := fI;
    rOut := LIMIT(rUmin, fI + fP + fD, rUmax);
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-PID-01",
    boundary=["切换到手动时由上一拍输出反算积分，保证输出连续（无扰）",
              "饱和期间积分冻结，退出饱和后才恢复积分，防积分饱和超调",
              "增益为负直接拒绝：正/反作用应由误差符号处理，负增益会破坏抗饱和判据"]))

A(S("FC_DL_SmithPredictorCalc", C, "Smith 预估器补偿量",
    "补偿后反馈 y_c = y + (y_model - y_model_delayed)；用于大纯滞后回路的等效去滞后。",
    "rMeas,REAL;rModel,REAL;rModelDelayed,REAL;rGain,REAL",
    "rFeedback,REAL;rComp,REAL;bOk,BOOL",
    "fComp,REAL",
    """    rFeedback := rMeas;
    rComp := 0.0;
    bOk := FALSE;
    IF (rGain <= 0.0) OR (rGain > 10.0) THEN
        bOk := FALSE;                             // 补偿增益越界（典型 1.0）
        RETURN;
    END_IF;
    IF rMeas <> rMeas THEN
        bOk := FALSE;                             // NaN 自反闸：测量值非法
        RETURN;
    END_IF;
    fComp := rGain * (rModel - rModelDelayed);    // 模型超前量
    rComp := fComp;
    rFeedback := rMeas + fComp;                   // 等效无滞后反馈
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-SMITH-02",
    boundary=["补偿量按增益缩放，增益上限 10 防模型失配时放大成振荡",
              "反馈值不钳位：Smith 预估器的价值就在于允许反馈超出测量量程"]))

A(S("FC_DL_AsymRateLimiterCalc", C, "非对称速率限制器",
    "上升与下降斜率分别限制：du_up = min(dt·rUp, Δ)，du_dn = max(-dt·rDn, Δ)。",
    "rTarget,REAL;rPrev,REAL;rDt_s,REAL;rRateUp,REAL;rRateDn,REAL",
    "rOut,REAL;rLimited,BOOL;bOk,BOOL",
    "fDelta,REAL;fMaxUp,REAL;fMaxDn,REAL",
    """    rOut := rPrev;
    rLimited := FALSE;
    bOk := FALSE;
    IF rDt_s <= 0.0 THEN
        bOk := FALSE;                             // 时间步非正：保持
        RETURN;
    END_IF;
    IF (rRateUp <= 0.0) OR (rRateDn <= 0.0) THEN
        bOk := FALSE;                             // 斜率必须为正（方向由符号表达）
        RETURN;
    END_IF;
    fDelta := rTarget - rPrev;                    // 待跟踪增量
    fMaxUp := rRateUp * rDt_s;                    // 本拍允许最大上升
    fMaxDn := rRateDn * rDt_s;                    // 本拍允许最大下降
    IF fDelta > fMaxUp THEN
        rOut := rPrev + fMaxUp;
        rLimited := TRUE;                         // 上升被限
    ELSIF fDelta < -fMaxDn THEN
        rOut := rPrev - fMaxDn;
        rLimited := TRUE;                         // 下降被限
    ELSE
        rOut := rTarget;
    END_IF;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-RATE-03",
    accept=["prev=0、target=100、dt=0.1、up=50/s、dn=20/s → 5.0（上升限幅）"]))

A(S("FC_DL_ValveStictionIndexCalc", C, "阀门粘滞指数（OP-PV 椭圆度）",
    "粘滞特征：OP 已变化而 PV 不动，随后 PV 阶跃跟随。用 |ΔPV|/|ΔOP| 的跨界分布定量。",
    "rOp_pct,REAL;rOpPrev_pct,REAL;rPv_pct,REAL;rPvPrev_pct,REAL;rDeadband_pct",
    "rRatio,REAL;bStiction,BOOL;rSlip,REAL;bOk,BOOL",
    "fDop,REAL;fDpv,REAL;fR,REAL",
    """    rRatio := 0.0;
    bStiction := FALSE;
    rSlip := 0.0;
    bOk := FALSE;
    IF (rOp_pct < 0.0) OR (rOp_pct > 100.0) OR (rPv_pct < -50.0) OR (rPv_pct > 150.0) THEN
        bOk := FALSE;                             // 量程越界：信号故障
        RETURN;
    END_IF;
    IF rDeadband_pct <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    fDop := ABS(rOp_pct - rOpPrev_pct);           // OP 变化量
    fDpv := ABS(rPv_pct - rPvPrev_pct);           // PV 变化量
    IF fDop < 1.0E-4 THEN
        bOk := TRUE;                              // OP 未动，本拍不参与统计
        rRatio := 0.0;
        RETURN;
    END_IF;
    fR := fDpv / fDop;                            // 跟随增益
    rRatio := fR;
    rSlip := fDpv;
    (* OP 越过死区而 PV 几乎不动，判粘滞（迟滞） *)
    bStiction := (fDop > rDeadband_pct) AND (fDpv < 0.1 * rDeadband_pct);
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-STIC-04",
    boundary=["OP 本拍未动时不累计、不置粘滞（避免稳态噪声被误判）",
              "粘滞判据要求 OP 越死区且 PV 跟随量 <10% 死区，两条件同时成立"]))

A(S("FC_DL_LoopOscillationIndexCalc", C, "回路振荡指数（过零率）",
    "在窗口内统计误差过零次数与幅值：过零率 > 0.25 次/采样且幅值稳定即判持续振荡。",
    "rErr,REAL;rErrPrev,REAL;iCross,INT;iWindowN,INT;rAmp_pct,REAL",
    "rCrossRate,REAL;bOsc,BOOL;bOk,BOOL",
    "iNewCross,INT;fRate,REAL",
    """    rCrossRate := 0.0;
    bOsc := FALSE;
    bOk := FALSE;
    IF iWindowN <= 0 THEN
        bOk := FALSE;                             // 窗口长度为 0：无法统计
        RETURN;
    END_IF;
    IF iCross < 0 THEN
        bOk := FALSE;                             // 计数为负：逻辑错
        RETURN;
    END_IF;
    IF rErr <> rErr THEN
        bOk := FALSE;                             // NaN 自反闸
        RETURN;
    END_IF;
    iNewCross := iCross;
    IF ((rErrPrev < 0.0) AND (rErr >= 0.0)) OR ((rErrPrev > 0.0) AND (rErr <= 0.0)) THEN
        iNewCross := iCross + 1;                  // 本拍发生符号翻转
    END_IF;
    fRate := INT_TO_REAL(iNewCross) / INT_TO_REAL(iWindowN);   // 过零率
    rCrossRate := fRate;
    bOsc := (fRate > 0.25) AND (rAmp_pct > 1.0);  // 频繁翻转 + 幅值可观
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-OSC-05",
    boundary=["过零率与幅值需同时满足；单纯噪声过零但幅值极小不判振荡（防误报）"]))

A(S("FC_DL_CrossCorrDelayCalc", C, "互相关估纯滞后",
    "用两点互相关近似：R(k)=Σ x(n)y(n-k)，取 R 最大处的 k 作为滞后拍数，再乘采样周期。",
    "rXnow,REAL;rXprev,REAL;rYnow,REAL;rYprev1,REAL;rYprev2,REAL;rTs_s,REAL",
    "rDelay_s,REAL;iLag,INT;bOk,BOOL",
    "fR0,REAL;fR1,REAL;fR2,REAL",
    """    rDelay_s := 0.0;
    iLag := 0;
    bOk := FALSE;
    IF rTs_s <= 0.0 THEN
        bOk := FALSE;                             // 采样周期非正
        RETURN;
    END_IF;
    IF (rXnow <> rXnow) OR (rYnow <> rYnow) THEN
        bOk := FALSE;                             // NaN 自反闸
        RETURN;
    END_IF;
    (* 三点互相关：lag 0 / 1 / 2 拍 *)
    fR0 := rXnow * rYnow;
    fR1 := rXnow * rYprev1 + rXprev * rYnow;
    fR2 := rXnow * rYprev2 + rXprev * rYprev1;
    IF (fR0 >= fR1) AND (fR0 >= fR2) THEN
        iLag := 0;
    ELSIF fR1 >= fR2 THEN
        iLag := 1;
    ELSE
        iLag := 2;
    END_IF;
    rDelay_s := INT_TO_REAL(iLag) * rTs_s;        // 换算为秒
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-XCORR-06",
    boundary=["三点互相关只能分辨 0~2 拍滞后；更大滞后须由上层滑动窗口扩展",
              "相关值全零时默认滞后 0（无信息），不返回错误以免打断自适应"]))

A(S("FC_DL_SilPfdAvgCalc", C, "SIL 验证 PFDavg 简化计算",
    "1oo1 结构：PFDavg = λDU·T1/2 + λDD·T2；按 IEC 61508 表 2 判定 SIL 等级。",
    "rLamDu_perh,REAL;rLamDd_perh,REAL;rTi_h,REAL;rT2_h,REAL",
    "rPfdAvg,REAL;iSil,INT;bOk,BOOL",
    "fPfd,REAL",
    """    rPfdAvg := 0.0;
    iSil := 0;
    bOk := FALSE;
    IF (rLamDu_perh < 0.0) OR (rLamDd_perh < 0.0) THEN
        bOk := FALSE;                             // 失效率为负：数据错
        RETURN;
    END_IF;
    IF (rTi_h <= 0.0) OR (rT2_h <= 0.0) THEN
        bOk := FALSE;                             // 测试间隔非正
        RETURN;
    END_IF;
    fPfd := rLamDu_perh * rTi_h / 2.0 + rLamDd_perh * rT2_h / 2.0;
    rPfdAvg := fPfd;
    IF fPfd < 1.0E-5 THEN
        iSil := 4;
    ELSIF fPfd < 1.0E-4 THEN
        iSil := 3;
    ELSIF fPfd < 1.0E-3 THEN
        iSil := 2;
    ELSIF fPfd < 1.0E-2 THEN
        iSil := 1;
    ELSE
        iSil := 0;                                // 不满足 SIL1
    END_IF;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-SIL-07",
    accept=["λDU=1e-7/h、Ti=8760 h、λDD=0、T2=8760 → PFD=4.38e-4，SIL2"],
    boundary=["仅适用 1oo1 单通道；冗余结构（1oo2/2oo3）须用对应公式，不得套用本式"]))

A(S("FC_DL_ProofTestIntervalCalc", C, "验证测试间隔上限计算",
    "由目标 PFDavg 反解允许测试间隔：Ti ≤ 2·(PFD_target - λDD·T2/2)/λDU。",
    "rPfdTarget,REAL;rLamDu_perh,REAL;rLamDd_perh,REAL;rT2_h,REAL;rTiMax_h",
    "rTi_h,REAL;bExceed,BOOL;bOk,BOOL",
    "fNum,REAL;fTi,REAL",
    """    rTi_h := 0.0;
    bExceed := FALSE;
    bOk := FALSE;
    IF rPfdTarget <= 0.0 THEN
        bOk := FALSE;                             // 目标 PFD 缺失
        RETURN;
    END_IF;
    IF rLamDu_perh <= 0.0 THEN
        bOk := FALSE;                             // 无危险未检出失效率：间隔可无限，公式失效
        RETURN;
    END_IF;
    IF rTiMax_h <= 0.0 THEN
        bOk := FALSE;                             // 设备允许最大间隔缺失
        RETURN;
    END_IF;
    fNum := rPfdTarget - rLamDd_perh * rT2_h / 2.0;   // 分配给 DU 的 PFD 份额
    IF fNum <= 0.0 THEN
        bExceed := TRUE;                          // DD 已吃掉全部预算
        rTi_h := 0.0;
        bOk := TRUE;
        RETURN;
    END_IF;
    fTi := 2.0 * fNum / rLamDu_perh;
    rTi_h := LIMIT(1.0, fTi, rTiMax_h);           // 不超过设备允许上限
    bExceed := fTi > rTiMax_h;                    // 预算要求超过设备能力
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-PT-08",
    boundary=["DD 份额吃掉全部 PFD 预算时返回 Ti=0 并置 bExceed，提示需改结构而非缩短间隔"]))

A(S("FC_DL_AlarmFloodSuppressCalc", C, "报警泛滥抑制（EEMUA 191）",
    "10 分钟窗口内报警数 >10 即进入泛滥态，按优先级抑制低优先级报警，保留首出。",
    "iCount10min,INT;rRatePer10min,REAL;iPriority,INT;iKeepPriority,INT",
    "bSuppress,BOOL;rRate,REAL;bFlood,BOOL;bOk,BOOL",
    "fRate,REAL",
    """    bSuppress := FALSE;
    rRate := 0.0;
    bFlood := FALSE;
    bOk := FALSE;
    IF iCount10min < 0 THEN
        bOk := FALSE;                             // 计数为负：逻辑错
        RETURN;
    END_IF;
    IF (iPriority < 1) OR (iPriority > 4) THEN
        bOk := FALSE;                             // 优先级越界（1 最高）
        RETURN;
    END_IF;
    IF (iKeepPriority < 1) OR (iKeepPriority > 4) THEN
        bOk := FALSE;                             // 保留阈值越界
        RETURN;
    END_IF;
    fRate := INT_TO_REAL(iCount10min);
    rRate := fRate;
    bFlood := fRate > 10.0;                       // EEMUA 191：>10 条/10 min 为泛滥
    IF bFlood THEN
        bSuppress := iPriority > iKeepPriority;   // 只保留高优先级
    END_IF;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-ALM-09",
    boundary=["泛滥态下抑制而非丢弃：被抑制的报警仍进入历史库，仅不推送操作员",
              "首出报警（优先级 1）永不被抑制"]))

A(S("FC_DL_BatchPhaseTransitionChk", C, "批处理相转移条件判定",
    "ISA-88 相转移需：全部前置条件成立 且 保持时间到 且 无异常锁存；三条件缺一不转。",
    "bCond1,BOOL;bCond2,BOOL;bCond3,BOOL;rHold_s,REAL;rHoldNeed_s,REAL;bFaultLatch,BOOL",
    "bTransition,BOOL;rMissing,REAL;bOk,BOOL",
    "iMiss,INT",
    """    bTransition := FALSE;
    rMissing := 0.0;
    bOk := FALSE;
    IF rHoldNeed_s < 0.0 THEN
        bOk := FALSE;                             // 保持时间设定为负
        RETURN;
    END_IF;
    IF rHold_s < 0.0 THEN
        bOk := FALSE;                             // 保持计时为负：计时器异常
        RETURN;
    END_IF;
    iMiss := 0;
    IF NOT bCond1 THEN
        iMiss := iMiss + 1;                       // 逐条计数，便于上层定位缺哪条
    END_IF;
    IF NOT bCond2 THEN
        iMiss := iMiss + 1;
    END_IF;
    IF NOT bCond3 THEN
        iMiss := iMiss + 1;
    END_IF;
    rMissing := INT_TO_REAL(iMiss);
    IF bFaultLatch THEN
        bTransition := FALSE;                     // 异常锁存优先于一切
        bOk := TRUE;
        RETURN;
    END_IF;
    bTransition := (iMiss = 0) AND (rHold_s >= rHoldNeed_s);
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-BATCH-10",
    boundary=["异常锁存优先级最高：即便全部条件满足也不转移，须人工复位",
              "返回缺失条件条数而非布尔，便于 HMI 提示具体缺哪一条"]))

A(S("FC_DL_RecipeParamVerifyCalc", C, "配方参数越界校验",
    "逐项校验配方值是否落在主配方允许区间；任一越界即拒绝下发并返回首错索引。",
    "rValue,REAL;rMin,REAL;rMax,REAL;iIndex,INT;rTolAbs,REAL",
    "bAccept,BOOL;iBadIndex,INT;rDev,REAL;bOk,BOOL",
    "fLo,REAL;fHi,REAL",
    """    bAccept := FALSE;
    iBadIndex := -1;
    rDev := 0.0;
    bOk := FALSE;
    IF rMax <= rMin THEN
        bOk := FALSE;                             // 区间非法：主配方本身有错
        RETURN;
    END_IF;
    IF iIndex < 0 THEN
        bOk := FALSE;                             // 索引为负
        RETURN;
    END_IF;
    IF rTolAbs < 0.0 THEN
        bOk := FALSE;                             // 容差为负
        RETURN;
    END_IF;
    fLo := rMin - rTolAbs;                        // 含容差的有效下限
    fHi := rMax + rTolAbs;                        // 含容差的有效上限
    IF (rValue < fLo) OR (rValue > fHi) THEN
        bAccept := FALSE;
        iBadIndex := iIndex;                      // 记录首错索引
        IF rValue < fLo THEN
            rDev := rValue - fLo;                 // 偏低（负）
        ELSE
            rDev := rValue - fHi;                 // 偏高（正）
        END_IF
        bOk := TRUE;
        RETURN;
    END_IF;
    bAccept := TRUE;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-RCP-11",
    boundary=["容差为绝对值（工程单位），不按百分比，避免量程不同导致容差歧义"]))

A(S("FC_DL_RingBufferIndexCalc", C, "环形缓冲写入索引与溢出判定",
    "写指针 = (head + 1) mod N；当写指针追上读指针即溢出，须丢弃最旧或拒绝写入。",
    "iHead,INT;iTail,INT;iSize,INT;bOverwrite,BOOL",
    "iNext,INT;bFull,BOOL;bOverflow,BOOL;bOk,BOOL",
    "iN,INT",
    """    iNext := 0;
    bFull := FALSE;
    bOverflow := FALSE;
    bOk := FALSE;
    IF iSize <= 0 THEN
        bOk := FALSE;                             // 缓冲长度为 0
        RETURN;
    END_IF;
    IF (iHead < 0) OR (iHead >= iSize) THEN
        bOk := FALSE;                             // 写指针越界：内存被踩
        RETURN;
    END_IF;
    IF (iTail < 0) OR (iTail >= iSize) THEN
        bOk := FALSE;                             // 读指针越界
        RETURN;
    END_IF;
    iN := (iHead + 1) MOD iSize;                  // 环形推进
    iNext := iN;
    IF iN = iTail THEN
        bFull := TRUE;                            // 追上读指针即满
        IF bOverwrite THEN
            bOverflow := TRUE;                    // 覆盖模式：置溢出标志供上层统计
        END_IF;
    END_IF;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-RING-12",
    boundary=["满判定为「写指针追上读指针」，故有效容量为 N-1 而非 N（牺牲一格换无歧义）",
              "覆盖模式下置 bOverflow 供统计，不静默丢数据"]))

A(S("FC_DL_MovingMedianFilterCalc", C, "三点滑动中值滤波",
    "取 a、b、c 三者中值：max(min(a,b), min(max(a,b), c))；对单点尖峰抑制效果优于均值。",
    "rA,REAL;rB,REAL;rC,REAL;rSpikeLimit,REAL",
    "rMedian,REAL;bSpike,BOOL;bOk,BOOL",
    "fLo,REAL;fHi,REAL;fM,REAL",
    """    rMedian := 0.0;
    bSpike := FALSE;
    bOk := FALSE;
    IF (rA <> rA) OR (rB <> rB) OR (rC <> rC) THEN
        bOk := FALSE;                             // NaN 自反闸：任一点非法即不出值
        RETURN;
    END_IF;
    fLo := MIN(rA, rB);                           // 两两较小
    fHi := MAX(rA, rB);                           // 两两较大
    fM := MIN(MAX(fLo, rC), fHi);                 // 三数中值
    rMedian := fM;
    IF rSpikeLimit > 0.0 THEN
        bSpike := ABS(rC - fM) > rSpikeLimit;     // 中心点偏离中值超限即判尖峰
    ELSE
        bSpike := FALSE;                          // 未设限不判
    END_IF;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-MED-13",
    boundary=["NaN 任一点出现即整拍不出值：中值滤波对 NaN 无免疫，必须前置自反闸"],
    accept=["a=10、b=100、c=11 → 中值 11；尖峰判定 |11-11|=0"]))

A(S("FC_DL_AdaptiveEmaWeightCalc", C, "自适应指数平滑权重",
    "权重 α 随残差自适应：α = α0 + (αmax-α0)·min(1, |e|/e_ref)；突变时加快跟随。",
    "rErr,REAL;rErrRef,REAL;rAlpha0,REAL;rAlphaMax,REAL",
    "rAlpha,REAL;rNorm,REAL;bOk,BOOL",
    "fN,REAL;fA,REAL",
    """    rAlpha := 0.0;
    rNorm := 0.0;
    bOk := FALSE;
    IF rErrRef <= 0.0 THEN
        bOk := FALSE;                             // 参考残差缺失
        RETURN;
    END_IF;
    IF (rAlpha0 <= 0.0) OR (rAlphaMax <= rAlpha0) OR (rAlphaMax > 1.0) THEN
        bOk := FALSE;                             // 权重区间非法（须 0<a0<amax≤1）
        RETURN;
    END_IF;
    fN := ABS(rErr) / rErrRef;                    // 归一化残差
    IF fN > 1.0 THEN
        fN := 1.0;                                // 饱和，避免 α 越界
    END_IF;
    rNorm := fN;
    fA := rAlpha0 + (rAlphaMax - rAlpha0) * fN;   // 线性插值
    rAlpha := LIMIT(0.0, fA, 1.0);
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-EMA-14",
    accept=["e=0、a0=0.1、amax=0.6、eref=2 → α=0.1；e=2 → α=0.6"]))

A(S("FC_DL_HaarDenoiseStepCalc", C, "Haar 小波单层去噪一步",
    "一层分解：cA=(x1+x2)/√2、cD=(x1-x2)/√2；对 cD 软阈值后重构，抑制白噪声。",
    "rX1,REAL;rX2,REAL;rThresh,REAL",
    "rOut1,REAL;rOut2,REAL;rDetail,REAL;bOk,BOOL",
    "fCa,REAL;fCd,REAL;fCdT,REAL;fS,REAL",
    """    rOut1 := rX1;                                 // 默认直通（阈值非法时不改动信号）
    rOut2 := rX2;
    rDetail := 0.0;
    bOk := FALSE;
    IF (rX1 <> rX1) OR (rX2 <> rX2) THEN
        bOk := FALSE;                             // NaN 自反闸
        RETURN;
    END_IF;
    IF rThresh < 0.0 THEN
        bOk := FALSE;                             // 阈值为负：软阈值无定义
        RETURN;
    END_IF;
    fS := 0.70710678;                             // 1/√2
    fCa := (rX1 + rX2) * fS;                      // 近似分量
    fCd := (rX1 - rX2) * fS;                      // 细节分量
    rDetail := fCd;
    (* 软阈值：sign(cD)·max(|cD|-T, 0) *)
    IF ABS(fCd) <= rThresh THEN
        fCdT := 0.0;                              // 低于阈值直接归零
    ELSIF fCd > 0.0 THEN
        fCdT := fCd - rThresh;
    ELSE
        fCdT := fCd + rThresh;
    END_IF;
    rOut1 := (fCa + fCdT) * fS;                   // 逆变换回时域
    rOut2 := (fCa - fCdT) * fS;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-WAV-15",
    boundary=["单层、两点一组：只适合按对分帧的快速粗滤，多分辨率需级联",
              "阈值非法时原样直通而非输出 0，避免静默把信号清零"],
    accept=["x1=3、x2=1、T=0 → 重构回 3/1（无损）；T=2 → 两值均被压向同一点"]))

A(S("FC_DL_QuadratureDecodeCalc", C, "正交编码器四倍频解码",
    "按 A/B 两相上一拍与当前拍的组合查表得方向与步数：每拍最多 ±1 计数（四倍频后 ±4）。",
    "bAPrev,BOOL;bBPrev,BOOL;bAnow,BOOL;bBnow,BOOL;iPpr,INT",
    "iDelta,INT;iCount,INT;bErr,BOOL;bOk,BOOL",
    "iState,INT;iPrevState,INT",
    """    iDelta := 0;
    iCount := 0;
    bErr := FALSE;
    bOk := FALSE;
    IF iPpr <= 0 THEN
        bOk := FALSE;                             // 每转脉冲数缺失
        RETURN;
    END_IF;
    iPrevState := 0;
    IF bAPrev THEN
        iPrevState := iPrevState + 2;             // A 权重 2
    END_IF;
    IF bBPrev THEN
        iPrevState := iPrevState + 1;             // B 权重 1
    END_IF;
    iState := 0;
    IF bAnow THEN
        iState := iState + 2;
    END_IF;
    IF bBnow THEN
        iState := iState + 1;
    END_IF;
    (* 合法转移：01->11->10->00 为正转，反向为反转；跳两格判丢步 *)
    IF (iState = iPrevState) THEN
        iDelta := 0;                              // 无变化
    ELSIF ((iPrevState = 0) AND (iState = 2)) OR ((iPrevState = 2) AND (iState = 3)) OR ((iPrevState = 3) AND (iState = 1)) OR ((iPrevState = 1) AND (iState = 0)) THEN
        iDelta := 1;                              // 正转一步
    ELSIF ((iPrevState = 0) AND (iState = 1)) OR ((iPrevState = 1) AND (iState = 3)) OR ((iPrevState = 3) AND (iState = 2)) OR ((iPrevState = 2) AND (iState = 0)) THEN
        iDelta := -1;                             // 反转一步
    ELSE
        bErr := TRUE;                             // 非法跳变：丢步或接线错
        iDelta := 0;
    END_IF;
    iCount := iDelta;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-ENC-16",
    boundary=["非法状态跳变（跳两格）置 bErr 且不计数：宁可丢一步也不给错方向",
              "本函数输出单拍增量，累计计数由上层累加（保持无状态）"]))

A(S("FC_DL_BacklashCompCalc", C, "反向间隙补偿量计算",
    "换向时一次性叠加间隙补偿：|Δcmd| 方向翻转即注入 comp，且限制单次补偿不超上限。",
    "rCmd,REAL;rCmdPrev,REAL;rBacklash_mm,REAL;rCompMax_mm,REAL;rPos_pct",
    "rCmdOut,REAL;bCompActive,BOOL;rComp_mm,REAL;bOk,BOOL",
    "fSignNow,REAL;fSignPrev,REAL;fComp,REAL",
    """    rCmdOut := rCmd;
    bCompActive := FALSE;
    rComp_mm := 0.0;
    bOk := FALSE;
    IF rBacklash_mm < 0.0 THEN
        bOk := FALSE;                             // 间隙为负：机械量不可能
        RETURN;
    END_IF;
    IF rCompMax_mm <= 0.0 THEN
        bOk := FALSE;                             // 补偿上限缺失
        RETURN;
    END_IF;
    IF (rPos_pct < 0.0) OR (rPos_pct > 100.0) THEN
        bOk := FALSE;                             // 位置百分比越界
        RETURN;
    END_IF;
    IF rCmd > rCmdPrev THEN
        fSignNow := 1.0;
    ELSIF rCmd < rCmdPrev THEN
        fSignNow := -1.0;
    ELSE
        fSignNow := 0.0;                          // 未动
    END_IF;
    IF rCmdPrev > 0.0 THEN
        fSignPrev := 1.0;
    ELSIF rCmdPrev < 0.0 THEN
        fSignPrev := -1.0;
    ELSE
        fSignPrev := 0.0;
    END_IF;
    IF (fSignNow <> 0.0) AND (fSignPrev <> 0.0) AND (fSignNow <> fSignPrev) THEN
        fComp := rBacklash_mm * fSignNow;         // 换向即注入一次
        fComp := LIMIT(-rCompMax_mm, fComp, rCompMax_mm);
        rComp_mm := fComp;
        rCmdOut := rCmd + fComp;
        bCompActive := TRUE;                      // 本拍发生补偿
    END_IF;
    bOk := TRUE;""",
    origin="original-author",
    sid="AU-BKL-17",
    boundary=["仅在方向翻转的当拍注入一次，不持续叠加（持续叠加会把间隙放大 N 倍）",
              "单次补偿量钳到 rCompMax_mm，防间隙参数错配导致飞车"]))

if __name__ == "__main__":
    for i, it in enumerate(B, 1):
        emit(it, "R179", i)
    print("batch6 落盘 %d 件" % len(B))
