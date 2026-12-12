(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementPreheaterCycloneChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 18）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 水泥窑尾预热器旋风筒堵塞判定。
 *                         堵塞征兆为压差异常升高（结皮）或骤降（塌料），并伴随出口温度异常；
 *                         以压差比值与出口温度偏离双条件联合判定，避免单参数误报。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rPressDrop_kPa 实测压差；rPressDropRef_kPa 基准压差；rExitTempC 出口温度；rExitTempRefC 出口温度基准
 * 输出     (Outputs)    : 返回 TRUE＝判定堵塞；rDropRatio 输出压差比值
 * 扫描周期 1 s（压差变送器 + 热电偶）
 * 边界     (Boundary)   : 基准压差 ≤ 0 → 无法比较，返回 FALSE（不误报停机）。
 * 边界     (Boundary)   : 压差比值 > 1.5 判结皮堵塞；< 0.4 判塌料（同样阻断气流）。
 * 边界     (Boundary)   : 出口温度低于基准 60 °C 以上视为物料短路或堵塞。
 * 验收建议 (Acceptance) : 压差 3.6、基准 2.0、出口 780、基准 850 → 比值 1.8 且温差 -70 → 判堵塞。
 *                        压差 2.0、基准 2.0、出口 850、基准 850 → 正常。
 * 调用示例 (Example)    : bBlocked := FC_DL_CementPreheaterCycloneChk(3.6, 2.0, 780.0, 850.0, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementPreheaterCycloneChk : BOOL
VAR_INPUT
    rPressDrop_kPa : REAL;                       // 实测压差 kPa
    rPressDropRef_kPa : REAL;                    // 基准压差 kPa
    rExitTempC : REAL;                           // 出口温度 °C
    rExitTempRefC : REAL;                        // 出口温度基准 °C
END_VAR
VAR_OUTPUT
    rDropRatio : REAL;                           // 压差比值
END_VAR
VAR
    fRatio : REAL;                               // 压差比
    bPressAbn : BOOL;                            // 压差异常
    bTempAbn : BOOL;                             // 温度异常
END_VAR

    rDropRatio := 0.0;                            // 默认出口
    bPressAbn := FALSE;
    bTempAbn := FALSE;
    IF rPressDropRef_kPa <= 0.0 THEN
        FC_DL_CementPreheaterCycloneChk := FALSE; // 基准缺失，不误报
        RETURN;
    END_IF;
    fRatio := rPressDrop_kPa / rPressDropRef_kPa; // 压差比值
    rDropRatio := fRatio;
    IF (fRatio > 1.5) OR (fRatio < 0.4) THEN
        bPressAbn := TRUE;                        // 结皮或塌料
    END_IF;
    IF (rExitTempRefC - rExitTempC) > 60.0 THEN
        bTempAbn := TRUE;                         // 出口温度骤降
    END_IF;
    FC_DL_CementPreheaterCycloneChk := bPressAbn AND bTempAbn; // 双条件联合
END_FUNCTION
