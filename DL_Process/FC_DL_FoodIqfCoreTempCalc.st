(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodIqfCoreTempCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   速冻（IQF）产品中心温度达到目标值所需时间估算。
 *   按平板导热近似：时间与厚度平方成正比、与温差成反比，系数由表面换热条件给定。
 *   输出预测时间与「是否在工艺窗口内」，超窗口要提示降厚度或降装载量。
 *   本件只做工程估算，精确值须由实测穿透曲线标定系数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据食品冻结时间估算的普朗克式（Planck）简化形式与 IQF 工艺惯例（中心 −18℃）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 厚度 5..120 mm；温差 5..60 K；系数 0.5..20；工艺窗口 1..240 min
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rThicknessMm       : REAL   ｜ 产品厚度 mm
// [IN  ] rDeltaTK           : REAL   ｜ 介质与初温温差 K
// [IN  ] rCoef              : REAL   ｜ 经验系数（由实测标定）
// [IN  ] nWindowMin         : INT    ｜ 工艺窗口上限 min
// [OUT ] rFreezeMin         : REAL   ｜ 预测冻结时间 min
// [OUT ] bInWindow          : BOOL   ｜ 在工艺窗口内
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: t = coef * (d/1000)^2 / ΔT * 3600 / 60 （分钟）
// 调用示例 / usage:
//   bOk := FC_DL_FoodIqfCoreTempCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodIqfCoreTempCalc : BOOL
VAR_INPUT
    rThicknessMm   : REAL   ;  // 产品厚度 mm
    rDeltaTK       : REAL   ;  // 介质与初温温差 K
    rCoef          : REAL   ;  // 经验系数（由实测标定）
    nWindowMin     : INT    ;  // 工艺窗口上限 min

END_VAR
VAR_OUTPUT
    rFreezeMin     : REAL   ;  // 预测冻结时间 min
    bInWindow      : BOOL   ;  // 在工艺窗口内
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rThk2          : REAL   ;  // 厚度平方
END_VAR
VAR CONSTANT
    DL_THK_DIV           : REAL   := 1000.0     ;  // mm 转 m 的倒数关系系数
    DL_MIN_T             : REAL   := 0.01       ;  // 温差保护下限

END_VAR
    bOk := FALSE;
    rFreezeMin := 0.0;
    bInWindow := FALSE;

    // 厚度与温差域检查：温差过小会让估算发散
    IF (rThicknessMm < 5.0) OR (rThicknessMm > 120.0) THEN
        RETURN;
    END_IF;
    IF rDeltaTK < DL_MIN_T THEN
        RETURN;
    END_IF;
    IF (rCoef < 0.5) OR (rCoef > 20.0) THEN
        RETURN;
    END_IF;
    IF (nWindowMin < 1) OR (nWindowMin > 240) THEN
        RETURN;
    END_IF;

    // 厚度换算到米后平方，与温差成反比
    rThk2 := (rThicknessMm / DL_THK_DIV) * (rThicknessMm / DL_THK_DIV);
    rFreezeMin := rCoef * rThk2 / rDeltaTK * 3600.0 / 60.0;

    // 工艺窗口判定：超窗口意味着产量或品质至少一项要牺牲
    IF rFreezeMin <= INT_TO_REAL(nWindowMin) THEN
        bInWindow := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_FoodIqfCoreTempCalc := bOk;
END_FUNCTION
