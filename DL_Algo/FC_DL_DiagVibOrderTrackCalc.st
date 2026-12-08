(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagVibOrderTrackCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   振动阶次跟踪参数计算：每转采样点数与阶次分辨率。
 *   阶次分析要求每转等角度采样，采样点数 = 最高关注阶次 × 每阶次点数 × 2（奈奎斯特）。
 *   阶次分辨率 = 每转采样点数 / 分析窗转数 的倒数关系，直接决定能否分开相邻阶次。
 *   输出同时给出数据量与窗转数，供上层判断缓冲区是否够用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据阶次分析（computed order tracking）采样定理与窗长关系
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 最高阶次 1..100；每阶次点数 2..64；窗转数 1..1024；轴频 1..600 Hz
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rMaxOrder          : REAL   ｜ 最高关注阶次
// [IN  ] nPtsPerOrder       : INT    ｜ 每阶次采样点数
// [IN  ] nWindowRev         : INT    ｜ 分析窗转数
// [IN  ] rShaftHz           : REAL   ｜ 轴旋转频率 Hz
// [OUT ] nSamplesPerRev     : DINT   ｜ 每转采样点数
// [OUT ] nWindowSamples     : DINT   ｜ 窗内总采样点
// [OUT ] rOrderRes          : REAL   ｜ 阶次分辨率
// [OUT ] rSampleHz          : REAL   ｜ 等效采样率 Hz
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: spr = ceil(maxorder*pts*2)；res = spr/windowrev 的阶次换算 = maxorder*pts*2/spr
// 调用示例 / usage:
//   bOk := FC_DL_DiagVibOrderTrackCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagVibOrderTrackCalc : BOOL
VAR_INPUT
    rMaxOrder      : REAL   ;  // 最高关注阶次
    nPtsPerOrder   : INT    ;  // 每阶次采样点数
    nWindowRev     : INT    ;  // 分析窗转数
    rShaftHz       : REAL   ;  // 轴旋转频率 Hz

END_VAR
VAR_OUTPUT
    nSamplesPerRev : DINT   ;  // 每转采样点数
    nWindowSamples : DINT   ;  // 窗内总采样点
    rOrderRes      : REAL   ;  // 阶次分辨率
    rSampleHz      : REAL   ;  // 等效采样率 Hz
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_NYQ               : INT    := 2          ;  // 奈奎斯特系数
    DL_MAX_SAMPLES       : DINT   := 1000000    ;  // 窗内采样点上限

END_VAR
    bOk := FALSE;
    nSamplesPerRev := 0;
    nWindowSamples := 0;
    rOrderRes := 0.0;
    rSampleHz := 0.0;

    IF (rMaxOrder < 1.0) OR (rMaxOrder > 100.0) THEN
        RETURN;
    END_IF;
    IF (nPtsPerOrder < 2) OR (nPtsPerOrder > 64) THEN
        RETURN;
    END_IF;
    IF (nWindowRev < 1) OR (nWindowRev > 1024) THEN
        RETURN;
    END_IF;
    IF rShaftHz <= 0.0 THEN
        RETURN;
    END_IF;

    // 每转采样点数 = 最高阶次 × 每阶次点数 × 奈奎斯特系数，向上取整
    rOrderRes := rMaxOrder * INT_TO_REAL(nPtsPerOrder) * INT_TO_REAL(DL_NYQ);
    nSamplesPerRev := REAL_TO_DINT(rOrderRes);
    IF DINT_TO_REAL(nSamplesPerRev) < rOrderRes THEN
        nSamplesPerRev := nSamplesPerRev + 1;   // 向上取整
    END_IF;

    // 窗内总点数 = 每转点数 × 转数；超上限则判失败，让上层缩窗
    nWindowSamples := nSamplesPerRev * INT_TO_DINT(nWindowRev);
    IF nWindowSamples > DL_MAX_SAMPLES THEN
        RETURN;
    END_IF;

    // 阶次分辨率 = 最高阶次 / (窗转数 × 每转点数/2)，即窗内可分辨的最小阶次间隔
    rOrderRes := rMaxOrder / (INT_TO_REAL(nWindowRev) * INT_TO_REAL(DL_NYQ));

    // 等效采样率：每转点数 × 轴频
    rSampleHz := DINT_TO_REAL(nSamplesPerRev) * rShaftHz;

    bOk := TRUE;
    FC_DL_DiagVibOrderTrackCalc := bOk;
END_FUNCTION
