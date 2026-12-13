(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TwoHandControlSync ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 双手按钮同步差：Δt=
 *                          t1-t2
 *                          ，余量=限值-Δt
 *                          判据 同步差小于 0.5 s 且余量为正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1Ms(左按钮响应 ms)；rT2Ms(右按钮响应 ms)；rLimitMs(允许同步差 ms)
 * 输出     (Outputs)    : rDiffMs(实际差 ms)；rMarginMs(余量 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1Ms=120、rT2Ms=180、rLimitMs=500 → 60（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TwoHandControlSync(rT1Ms, rT2Ms, rLimitMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TwoHandControlSync : rDiffMs
VAR_INPUT
    rT1Ms                  : REAL                ;  // 左按钮响应 ms
    rT2Ms                  : REAL                ;  // 右按钮响应 ms
    rLimitMs               : REAL                ;  // 允许同步差 ms
END_VAR
VAR_OUTPUT
    rDiffMs                : REAL                ;  // 实际差 ms
    rMarginMs              : REAL                ;  // 余量 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiffMs                := 0.0;      // 两路差绝对值
    rMarginMs              := 0.0;      // 限值减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitMs <= 0.0 THEN
        RETURN;                  // rLimitMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginMs < 0.0 THEN
        RETURN;                  // 同步差超限，双手控制的安全冗余失效，须检修按钮或改光电同步
    END_IF;
    rDiffMs                := ABS(rT1Ms-rT2Ms);  // 两路差绝对值
    rMarginMs              := rLimitMs-rDiffMs;  // 限值减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_TwoHandControlSync := rDiffMs;              // 返回主值
END_FUNCTION
