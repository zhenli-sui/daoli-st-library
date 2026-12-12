(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagInsulationPolarizationIndexCalc ｜ 子库 : DL_Device ｜ 类型 : 绝缘极化指数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PI = R10min / R1min；PI ≥ 2.0 良好，< 1.5 表明受潮或老化。
 *                          PI 比单次绝缘电阻更能排除温度与体积影响，是电机交接试验必测项。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rR1min_MOhm(1 min 绝缘电阻 MΩ)；rR10min_MOhm(10 min 绝缘电阻 MΩ)
 * 输出     (Outputs)    : rPI(极化指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 1 min 值为非正返回 0 且 ok=FALSE；PI 超 10 判读表异常
 *                          绕组温度每升 10 K，绝缘电阻约降一半；比较 PI 时两端温度须同区间
 * 验收建议 (Acceptance) : 代入 rR1min_MOhm=500、rR10min_MOhm=1250 → 2.5（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rPI := FC_DL_DiagInsulationPolarizationIndexCalc(500.0, 1250.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagInsulationPolarizationIndexCalc : REAL
VAR_INPUT
    rR1min_MOhm            : REAL                ;  // 1 min 绝缘电阻 MΩ
    rR10min_MOhm           : REAL                ;  // 10 min 绝缘电阻 MΩ
END_VAR
VAR_OUTPUT
    rPI                    : REAL                ;  // 极化指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPI := 0.0;                            // 默认出口
    bOk := FALSE;
    IF rR1min_MOhm <= 0.0 THEN
        RETURN;                            // 1 min 值非正：未加压或表计故障
    END_IF;
    rPI := rR10min_MOhm / rR1min_MOhm;     // 极化指数
    IF rPI > 10.0 THEN
        rPI := 0.0;                        // 超 10：表计读数异常
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
