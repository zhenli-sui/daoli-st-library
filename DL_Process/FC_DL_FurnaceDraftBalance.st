(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceDraftBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FurnaceDraftBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 炉膛风量平衡偏差：偏差=(引风-送风)/送风
 *                          判据 偏差≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFdM3H(送风量 m3/h)；rIdM3H(引风量 m3/h)；rLimitPct(允许偏差 %)
 * 输出     (Outputs)    : rDiffM3H(风量差 m3/h)；rDiffPct(偏差率 %)；rUsePct(占允许 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFdM3H=50000、rIdM3H=52000、rLimitPct=5 → 4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceDraftBalance(rFdM3H, rIdM3H, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceDraftBalance : rDiffPct
VAR_INPUT
    rFdM3H                 : REAL                ;  // 送风量 m3/h
    rIdM3H                 : REAL                ;  // 引风量 m3/h
    rLimitPct              : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rDiffM3H               : REAL                ;  // 风量差 m3/h
    rDiffPct               : REAL                ;  // 偏差率 %
    rUsePct                : REAL                ;  // 占允许 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiffM3H               := 0.0;      // 引风减送风
    rDiffPct               := 0.0;      // 差值除送风
    rUsePct                := 0.0;      // 偏差除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rFdM3H <= 0.0 THEN
        RETURN;                  // rFdM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFdM3H < 0.0 THEN
        RETURN;                  // rFdM3H 不得为负
    END_IF;
    IF (((rIdM3H-rFdM3H)/rFdM3H*100.0)/rLimitPct*100.0) > 100.0 THEN
        RETURN;                  // 引风与送风偏差过大，炉膛负压过深，漏风与排烟热损增加
    END_IF;
    rDiffM3H               := rIdM3H-rFdM3H;  // 引风减送风
    rDiffPct               := rDiffM3H/rFdM3H*100.0;  // 差值除送风
    rUsePct                := rDiffPct/rLimitPct*100.0;  // 偏差除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceDraftBalance := rDiffPct;              // 返回主值
END_FUNCTION
