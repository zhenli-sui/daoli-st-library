(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortUkcWindowCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   富余水深（UKC）校核与可作业潮窗时长。
 *     所需水深 = 吃水 + UKC + 下沉量（squat）；可用水深 = 海图水深 + 当前潮高。
 *     UKC 是船底与海底的最小安全余量，软底质 0.3 m、硬底质 0.6 m 是惯例，
 *     但在涌浪大的开敞泊位要按 10% 吃水取。
 *     潮高按余弦近似 tide = A·cos(2π·t/T)，t 为距高潮时刻；
 *     可作业窗口 = 2·(T/2π)·acos[(required − chart)/A]，即潮位高于阈值的时段长度。
 *     本件是工程估算，实际靠泊需以港方实测潮位与引航员判断为准。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 水深/吃水/余量 m；潮周期 h；相位为距高潮小时（可为负）
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDraftM        : REAL                   ｜ 船舶吃水 m
// [IN  ] fUkcReqM       : REAL                   ｜ 要求富余水深 m
// [IN  ] fSquatM        : REAL                   ｜ 航行下沉量 m
// [IN  ] fChartDepthM   : REAL                   ｜ 海图水深 m
// [IN  ] fTideAmpM      : REAL                   ｜ 潮差半幅 m
// [IN  ] fTidePeriodH   : REAL                   ｜ 潮周期 h
// [IN  ] fTidePhaseH    : REAL                   ｜ 距高潮时刻 h
// [OUT ] fTideNowM      : REAL                   ｜ 当前潮高 m
// [OUT ] fMarginM       : REAL                   ｜ 富余量 m（可用−所需）
// [OUT ] fWindowH       : REAL                   ｜ 可作业窗口时长 h
// [OUT ] bPass          : BOOL                   ｜ 当前满足 UKC
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fRequired      : REAL                   ｜ 所需水深 m
// [LOC ] fArg           : REAL                   ｜ 余弦阈值
// 计算口径 / formula: tide = A·cos(2π·phase/T) ；margin = chart+tide − (draft+ukc+squat) ；win = 2·T/2π·acos((req−chart)/A)
// 调用示例 / usage:
//   bV := FC_DL_PortUkcWindowCalc(fDraftM := 12.5, fUkcReqM := 0.6, fSquatM := 0.35,
//             fChartDepthM := 12.0, fTideAmpM := 2.2, fTidePeriodH := 12.4, fTidePhaseH := 1.0,
//             fTideNowM => fT, fMarginM => fM, fWindowH => fW, bPass => bP, bOk => bOk);
//     // 潮高 2.2×cos(0.507)=1.92 m；可用 13.92 ＞ 需 13.45 → 余 0.47 m 通过；窗口 2×1.68=3.36 h
// 扫描周期 / scan:  每船靠泊前按当时潮位算一次；建议 15 min 刷新；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortUkcWindowCalc : BOOL
VAR_INPUT
    fDraftM        : REAL                  ;  // 船舶吃水 m / Ship draft in metres
    fUkcReqM       : REAL                  ;  // 要求富余水深 m / Required under-keel clearance
    fSquatM        : REAL                  ;  // 航行下沉量 m / Squat in metres
    fChartDepthM   : REAL                  ;  // 海图水深 m / Charted depth in metres
    fTideAmpM      : REAL                  ;  // 潮差半幅 m / Tidal amplitude in metres
    fTidePeriodH   : REAL                  ;  // 潮周期 h / Tidal period in hours
    fTidePhaseH    : REAL                  ;  // 距高潮时刻 h / Hours from high water
END_VAR
VAR_OUTPUT
    fTideNowM      : REAL                  ;  // 当前潮高 m / Tide height now
    fMarginM       : REAL                  ;  // 富余量 m（可用−所需） / Margin, available minus required
    fWindowH       : REAL                  ;  // 可作业窗口时长 h / Operable window in hours
    bPass          : BOOL                  ;  // 当前满足 UKC / UKC satisfied now
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fRequired      : REAL                  ;  // 所需水深 m / Required depth in metres
    fArg           : REAL                  ;  // 余弦阈值 / Cosine threshold
END_VAR
VAR CONSTANT
    DL_TWO_PI            : REAL       := 6.28318531    ;  // 2π / Two pi
    DL_TINY              : REAL       := 1.0E-6        ;  // 微小量哨兵 / Tiny sentinel
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortUkcWindowCalc := FALSE;
bOk := FALSE; bPass := FALSE;
fTideNowM := 0.0; fMarginM := 0.0; fWindowH := 0.0;
fRequired := 0.0; fArg := 0.0;

(* 段 1：全域闸 *)
IF (fDraftM < 1.0) OR (fDraftM > 25.0) THEN RETURN; END_IF;            // 吃水越界 / Draft out of range
IF (fUkcReqM < 0.1) OR (fUkcReqM > 5.0) THEN RETURN; END_IF;           // 富余水深越界 / UKC out of range
IF (fSquatM < 0.0) OR (fSquatM > 3.0) THEN RETURN; END_IF;             // 下沉量越界 / Squat out of range
IF (fChartDepthM < 2.0) OR (fChartDepthM > 40.0) THEN RETURN; END_IF;  // 海图水深越界 / Chart depth out of range
IF (fTideAmpM <= 0.0) OR (fTideAmpM > 12.0) THEN RETURN; END_IF;       // 潮幅越界 / Amplitude out of range
IF (fTidePeriodH < 6.0) OR (fTidePeriodH > 30.0) THEN RETURN; END_IF;  // 周期越界 / Period out of range
IF (fTidePhaseH < -30.0) OR (fTidePhaseH > 30.0) THEN RETURN; END_IF;  // 相位越界 / Phase out of range

(* 段 2：当前潮高与富余量 *)
fTideNowM := fTideAmpM * COS(DL_TWO_PI * fTidePhaseH / fTidePeriodH);  // 余弦潮型 / Cosine tide
fRequired := fDraftM + fUkcReqM + fSquatM;                            // 所需水深 / Required depth
fMarginM := (fChartDepthM + fTideNowM) - fRequired;                   // 富余量 / Margin
bPass := fMarginM >= 0.0;                                             // 当前是否达标 / Pass now

(* 段 3：可作业窗口（潮幅恒 >0；|arg|≥1 即为全天或全禁） *)
fArg := (fRequired - fChartDepthM) / fTideAmpM;                        // 阈值对应的余弦值 / Cosine threshold
IF fArg >= 1.0 - DL_TINY THEN
    fWindowH := 0.0;                                                  // 任何潮位都不足 / Never enough
ELSE
    IF fArg <= -1.0 + DL_TINY THEN
        fWindowH := fTidePeriodH;                                     // 全潮期可作业 / Entire period
    ELSE
        fWindowH := 2.0 * (fTidePeriodH / DL_TWO_PI) * ACOS(fArg);    // 半窗×2 / Double the half window
    END_IF;
END_IF;
bOk := TRUE;
FC_DL_PortUkcWindowCalc := bOk;

END_FUNCTION
