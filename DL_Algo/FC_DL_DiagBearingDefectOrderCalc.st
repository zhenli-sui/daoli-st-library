(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBearingDefectOrderCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   轴承故障特征阶次与实测峰值的匹配判定。
 *   阶次 = 特征频率 / 轴频，与转速无关，是变速工况下唯一可靠的比对口径。
 *   实测峰值阶次与理论阶次偏差在容差内即判「命中」，命中则故障类型基本确定。
 *   变速设备必须用阶次而非频率——直接用 Hz 比对，转速一变就全错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据阶次分析（order tracking）与 ISO 15243 轴承失效模式识别惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 阶次 0.1..50；容差 0.001..1；输出偏差、命中与判定
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTheoryOrder       : REAL   ｜ 理论特征阶次（BPFO/BPFI 等换算）
// [IN  ] rPeakOrder         : REAL   ｜ 实测峰值阶次
// [IN  ] rTolOrder          : REAL   ｜ 允许偏差 阶
// [IN  ] rPeakAmp           : REAL   ｜ 峰值幅值（用于排除底噪误判）
// [IN  ] rNoiseFloor        : REAL   ｜ 底噪幅值
// [OUT ] rDevOrder          : REAL   ｜ 阶次偏差
// [OUT ] bHit               : BOOL   ｜ 在容差内且高于底噪
// [OUT ] rSnr               : REAL   ｜ 峰值/底噪 比
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: dev = peak - theory；hit = |dev|<=tol and amp/noise>=3
// 调用示例 / usage:
//   bOk := FC_DL_DiagBearingDefectOrderCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagBearingDefectOrderCalc : BOOL
VAR_INPUT
    rTheoryOrder   : REAL   ;  // 理论特征阶次（BPFO/BPFI 等换算）
    rPeakOrder     : REAL   ;  // 实测峰值阶次
    rTolOrder      : REAL   ;  // 允许偏差 阶
    rPeakAmp       : REAL   ;  // 峰值幅值（用于排除底噪误判）
    rNoiseFloor    : REAL   ;  // 底噪幅值

END_VAR
VAR_OUTPUT
    rDevOrder      : REAL   ;  // 阶次偏差
    bHit           : BOOL   ;  // 在容差内且高于底噪
    rSnr           : REAL   ;  // 峰值/底噪 比
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rAbsDev        : REAL   ;  // 偏差绝对值
END_VAR
VAR CONSTANT
    DL_MIN_ORDER         : REAL   := 0.1        ;  // 最小有效阶次
    DL_MIN_SNR           : REAL   := 3.0        ;  // 最小信噪比
    DL_EPS               : REAL   := 0.000001   ;  // 除零保护

END_VAR
    bOk := FALSE;
    bHit := FALSE;
    rDevOrder := 0.0;
    rSnr := 0.0;

    // 阶次与容差域检查
    IF (rTheoryOrder < DL_MIN_ORDER) OR (rTheoryOrder > 50.0) THEN
        RETURN;
    END_IF;
    IF (rTolOrder <= 0.0) OR (rTolOrder > 1.0) THEN
        RETURN;
    END_IF;

    rDevOrder := rPeakOrder - rTheoryOrder;
    IF rDevOrder < 0.0 THEN
        rAbsDev := -rDevOrder;
    ELSE
        rAbsDev := rDevOrder;
    END_IF;

    // 信噪比：底噪近零时给一个极大值，避免除零把有效峰值判掉
    IF rNoiseFloor < DL_EPS THEN
        rSnr := 999.0;
    ELSE
        rSnr := rPeakAmp / rNoiseFloor;
    END_IF;

    // 命中需同时满足阶次吻合与信噪比达标，只看阶次会被底噪骗
    IF (rAbsDev <= rTolOrder) AND (rSnr >= DL_MIN_SNR) THEN
        bHit := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagBearingDefectOrderCalc := bOk;
END_FUNCTION
