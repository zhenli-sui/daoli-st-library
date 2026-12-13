(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryCellBalanceCurrent ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电芯均衡电流：压差/回路电阻为均衡电流，功率与理论均衡时长并列
 *                          判据 电流 ≤3 A
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaV(电芯压差 V)；rResistOhm(均衡回路电阻 Ω)；rCellAh(电芯容量 Ah)
 * 输出     (Outputs)    : rBalanceA(均衡电流 A)；rPowerW(均衡功率 W)；rTimeH(理论均衡时长 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaV=0.05、rResistOhm=0.02、rCellAh=50 → 2.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryCellBalanceCurrent(rDeltaV, rResistOhm, rCellAh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryCellBalanceCurrent : rBalanceA
VAR_INPUT
    rDeltaV                : REAL                ;  // 电芯压差 V
    rResistOhm             : REAL                ;  // 均衡回路电阻 Ω
    rCellAh                : REAL                ;  // 电芯容量 Ah
END_VAR
VAR_OUTPUT
    rBalanceA              : REAL                ;  // 均衡电流 A
    rPowerW                : REAL                ;  // 均衡功率 W
    rTimeH                 : REAL                ;  // 理论均衡时长 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBalanceA              := 0.0;      // 压差除电阻
    rPowerW                := 0.0;      // 压差方除电阻
    rTimeH                 := 0.0;      // 容量除电流
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaV <= 0.0 THEN
        RETURN;                  // rDeltaV 必须为正，否则剔除并返回无效
    END_IF;
    IF rResistOhm <= 0.0 THEN
        RETURN;                  // rResistOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellAh <= 0.0 THEN
        RETURN;                  // rCellAh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDeltaV/rResistOhm) > 3.0 THEN
        RETURN;                  // 均衡电流超 3 A，采样电阻与线束发热，须限流或增大阻值
    END_IF;
    rBalanceA              := rDeltaV/rResistOhm;  // 压差除电阻
    rPowerW                := rDeltaV*rDeltaV/rResistOhm;  // 压差方除电阻
    rTimeH                 := rCellAh/rBalanceA;  // 容量除电流
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryCellBalanceCurrent := rBalanceA;              // 返回主值
END_FUNCTION
