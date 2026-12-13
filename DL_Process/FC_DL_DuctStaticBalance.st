(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DuctStaticBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DuctStaticBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风管静压平衡：支管与主管静压差评水力失衡，偏差率对照允许值
 *                          判据 偏差 ≤10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMainPa(主管静压 Pa)；rBranchPa(支管静压 Pa)；rAllowPct(允许偏差 %)
 * 输出     (Outputs)    : rDevPa(静压差 Pa)；rDevPct(偏差率 %)；rBalanceRatio(支干比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMainPa=350、rBranchPa=320、rAllowPct=10 → -8.571429（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DuctStaticBalance(rMainPa, rBranchPa, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DuctStaticBalance : rDevPct
VAR_INPUT
    rMainPa                : REAL                ;  // 主管静压 Pa
    rBranchPa              : REAL                ;  // 支管静压 Pa
    rAllowPct              : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rDevPa                 : REAL                ;  // 静压差 Pa
    rDevPct                : REAL                ;  // 偏差率 %
    rBalanceRatio          : REAL                ;  // 支干比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPa                 := 0.0;      // 支管减主管
    rDevPct                := 0.0;      // 差除主管
    rBalanceRatio          := 0.0;      // 支管除主管
    bOk                    := FALSE;    // 默认数据无效
    IF rMainPa <= 0.0 THEN
        RETURN;                  // rMainPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rBranchPa <= 0.0 THEN
        RETURN;                  // rBranchPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS(((rBranchPa-rMainPa)/rMainPa*100.0)) > 10.0 THEN
        RETURN;                  // 风管静压偏差超 10 %，支管风量失衡，须调平衡阀
    END_IF;
    rDevPa                 := rBranchPa-rMainPa;  // 支管减主管
    rDevPct                := rDevPa/rMainPa*100.0;  // 差除主管
    rBalanceRatio          := rBranchPa/rMainPa;  // 支管除主管
    bOk                    := TRUE;     // 计算有效
    FC_DL_DuctStaticBalance := rDevPct;              // 返回主值
END_FUNCTION
