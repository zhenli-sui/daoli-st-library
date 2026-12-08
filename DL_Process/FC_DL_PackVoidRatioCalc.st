(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackVoidRatioCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   包装箱空隙率计算与限值判定。
 *   空隙率 = 1 − 内容物体积 / 箱内有效容积；电商包装常要求 ≤ 40%。
 *   空隙率过高不仅浪费运费（体积重），还会在运输中造成内容物窜动破损。
 *   输出空隙率与建议箱型缩小比例，供选箱算法直接使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据电商包装体积重（抛重）计费惯例与 ISTA 运输包装空隙控制实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 箱内容积 100..500000 cm³；内容物体积 0..同箱容积
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBoxVolCm3         : REAL   ｜ 箱内有效容积 cm³
// [IN  ] rContentVolCm3     : REAL   ｜ 内容物实际体积 cm³
// [IN  ] rLimitPct          : REAL   ｜ 空隙率限值 %
// [OUT ] rVoidPct           : REAL   ｜ 空隙率 %
// [OUT ] rShrinkRatio       : REAL   ｜ 建议箱容缩减比（1=不需缩）
// [OUT ] bOverLimit         : BOOL   ｜ 超限
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: void = (1 - content/box)*100；shrink = content/(box*(1-limit/100))
// 调用示例 / usage:
//   bOk := FC_DL_PackVoidRatioCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackVoidRatioCalc : BOOL
VAR_INPUT
    rBoxVolCm3     : REAL   ;  // 箱内有效容积 cm³
    rContentVolCm3 : REAL   ;  // 内容物实际体积 cm³
    rLimitPct      : REAL   ;  // 空隙率限值 %

END_VAR
VAR_OUTPUT
    rVoidPct       : REAL   ;  // 空隙率 %
    rShrinkRatio   : REAL   ;  // 建议箱容缩减比（1=不需缩）
    bOverLimit     : BOOL   ;  // 超限
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_MIN_BOX           : REAL   := 100.0      ;  // 箱容下限 cm³
    DL_HI_PCT            : REAL   := 100.0      ;  // 百分比满值

END_VAR
    bOk := FALSE;
    rVoidPct := 0.0;
    rShrinkRatio := 1.0;
    bOverLimit := FALSE;

    IF rBoxVolCm3 < DL_MIN_BOX THEN
        RETURN;
    END_IF;
    IF (rContentVolCm3 < 0.0) OR (rContentVolCm3 > rBoxVolCm3) THEN
        RETURN;
    END_IF;
    IF (rLimitPct < 0.0) OR (rLimitPct > 95.0) THEN
        RETURN;
    END_IF;

    rVoidPct := (1.0 - rContentVolCm3 / rBoxVolCm3) * DL_HI_PCT;

    // 超限时给出"刚好达标"的箱容缩减比，选箱系统据此换小一号箱
    IF rVoidPct > rLimitPct THEN
        bOverLimit := TRUE;
        rShrinkRatio := rContentVolCm3 / (rBoxVolCm3 * (1.0 - rLimitPct / DL_HI_PCT));
        IF rShrinkRatio > 1.0 THEN
            rShrinkRatio := 1.0;
        END_IF;
    END_IF;

    bOk := TRUE;
    FC_DL_PackVoidRatioCalc := bOk;
END_FUNCTION
