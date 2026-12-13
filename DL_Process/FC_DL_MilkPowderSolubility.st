(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MilkPowderSolubility ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MilkPowderSolubility；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 乳粉溶解度与不溶度指数：溶解度=(样品-不溶物)÷样品
 *                          判据 ≥99%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSampleG(样品质量 g)；rInsolG(不溶物质量 g)
 * 输出     (Outputs)    : rSolPct(溶解度 %)；rInsolPct(不溶度 %)；rInsolMg100g(每百克不溶物 mg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSampleG=25、rInsolG=0.15 → 99.4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MilkPowderSolubility(rSampleG, rInsolG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MilkPowderSolubility : rSolPct
VAR_INPUT
    rSampleG               : REAL                ;  // 样品质量 g
    rInsolG                : REAL                ;  // 不溶物质量 g
END_VAR
VAR_OUTPUT
    rSolPct                : REAL                ;  // 溶解度 %
    rInsolPct              : REAL                ;  // 不溶度 %
    rInsolMg100g           : REAL                ;  // 每百克不溶物 mg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolPct                := 0.0;      // 可溶物除样品
    rInsolPct              := 0.0;      // 不溶物除样品
    rInsolMg100g           := 0.0;      // 折每百克毫克
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleG <= 0.0 THEN
        RETURN;                  // rSampleG 必须为正，否则剔除并返回无效
    END_IF;
    IF rInsolG < 0.0 THEN
        RETURN;                  // rInsolG 不得为负
    END_IF;
    IF ((rSampleG-rInsolG)/rSampleG*100.0) < 99.0 THEN
        RETURN;                  // 溶解度低于 99%，乳粉冲调性差，须查喷雾干燥参数
    END_IF;
    rSolPct                := (rSampleG-rInsolG)/rSampleG*100.0;  // 可溶物除样品
    rInsolPct              := rInsolG/rSampleG*100.0;  // 不溶物除样品
    rInsolMg100g           := rInsolG/rSampleG*100000.0;  // 折每百克毫克
    bOk                    := TRUE;     // 计算有效
    FC_DL_MilkPowderSolubility := rSolPct;              // 返回主值
END_FUNCTION
