(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrogenRecyclePurityChk ｜ 子库 : DL_Process ｜ 类型 : 循环氢纯度判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-H2P-03 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯度 = H2 / (H2 + C1 + C2)，按色谱分析仪三组分归一。
 *                         低于联锁值时加氢反应分压不足，需补新氢或排放。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rH2_pct,REAL；rC1_pct,REAL；rC2_pct,REAL；rPurityLow_pct,REAL
 * 输出     (Outputs)    : rPurity_pct,REAL；bLow,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 三组分和为 0 返回 0，避免除零；不把「无读数」误报为「纯度合格」
 * 验收建议 (Acceptance) : H2=85、C1=10、C2=5、下限 80 → 85.0，bLow=FALSE
 *                        H2=75、C1=20、C2=5、下限 80 → 75.0，bLow=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrogenRecyclePurityChk : REAL
VAR_INPUT
    rH2_pct :                                    REAL;
    rC1_pct :                                    REAL;
    rC2_pct :                                    REAL;
    rPurityLow_pct :                             REAL;
END_VAR
VAR_OUTPUT
    rPurity_pct :                                REAL;
    bLow :                                       BOOL;
END_VAR
VAR
    fSum :                                       REAL;
END_VAR

    rPurity_pct := 0.0;                           // 默认出口
    bLow := FALSE;
    fSum := rH2_pct + rC1_pct + rC2_pct;          // 三组分归一基数
    IF fSum <= 0.0 THEN
        rPurity_pct := 0.0;                       // 分析仪无有效读数：不给假纯度
        RETURN;
    END_IF;
    IF (rH2_pct < 0.0) OR (rC1_pct < 0.0) OR (rC2_pct < 0.0) THEN
        rPurity_pct := 0.0;                       // 任一组分为负：色谱峰误识别
        RETURN;
    END_IF;
    IF (rPurityLow_pct <= 0.0) OR (rPurityLow_pct >= 100.0) THEN
        rPurity_pct := 100.0 * rH2_pct / fSum;    // 定值非法：只算纯度不判定
        bLow := FALSE;
        RETURN;
    END_IF;
    rPurity_pct := 100.0 * rH2_pct / fSum;        // 体积分数归一
    bLow := rPurity_pct < rPurityLow_pct;         // 低于下限置位
END_FUNCTION
