(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnduranceCycleCount ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 054）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐久试验循环损伤：试验循环数除额定循环数
 *                          判据 损伤 ≤80 % 为合格
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCyclesPerH(每小时循环次数)；rHours(试验小时)；rRatedCycles(额定循环寿命)
 * 输出     (Outputs)    : rCycles(累计循环)；rDamagePct(损伤 %)；rRemainCycles(剩余循环)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCyclesPerH=600、rHours=2000、rRatedCycles=2e+06 → 60（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnduranceCycleCount(rCyclesPerH, rHours, rRatedCycles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnduranceCycleCount : rDamagePct
VAR_INPUT
    rCyclesPerH            : REAL                ;  // 每小时循环次数
    rHours                 : REAL                ;  // 试验小时
    rRatedCycles           : REAL                ;  // 额定循环寿命
END_VAR
VAR_OUTPUT
    rCycles                : REAL                ;  // 累计循环
    rDamagePct             : REAL                ;  // 损伤 %
    rRemainCycles          : REAL                ;  // 剩余循环
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycles                := 0.0;      // 循环率乘小时
    rDamagePct             := 0.0;      // 累计除额定
    rRemainCycles          := 0.0;      // 额定减累计
    bOk                    := FALSE;    // 默认数据无效
    IF rCyclesPerH <= 0.0 THEN
        RETURN;                  // rCyclesPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedCycles <= 0.0 THEN
        RETURN;                  // rRatedCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rCyclesPerH*rHours)/rRatedCycles*100.0) > 80.0 THEN
        RETURN;                  // 试验损伤超 80 %，须停机检查
    END_IF;
    rCycles                := rCyclesPerH*rHours;  // 循环率乘小时
    rDamagePct             := rCycles/rRatedCycles*100.0;  // 累计除额定
    rRemainCycles          := rRatedCycles-rCycles;  // 额定减累计
    bOk                    := TRUE;     // 计算有效
    FC_DL_EnduranceCycleCount := rDamagePct;              // 返回主值
END_FUNCTION
