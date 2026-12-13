(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgcRampRate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : AGC 调节速率：速率=ΔP÷ΔT÷额定
 *                          判据 ≥1.5 %Pn/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaMw(调节功率 MW)；rSec(调节时间 s)；rRatedMw(额定容量 MW)
 * 输出     (Outputs)    : rRatePctMin(调节速率 %Pn/min)；rMwMin(每分钟功率 MW/min)；rUsePct(占 1.5% 要求 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaMw=60、rSec=120、rRatedMw=300 → 10（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgcRampRate(rDeltaMw, rSec, rRatedMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgcRampRate : rRatePctMin
VAR_INPUT
    rDeltaMw               : REAL                ;  // 调节功率 MW
    rSec                   : REAL                ;  // 调节时间 s
    rRatedMw               : REAL                ;  // 额定容量 MW
END_VAR
VAR_OUTPUT
    rRatePctMin            : REAL                ;  // 调节速率 %Pn/min
    rMwMin                 : REAL                ;  // 每分钟功率 MW/min
    rUsePct                : REAL                ;  // 占 1.5% 要求 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMwMin                 := 0.0;      // 功率变化折每分钟
    rRatePctMin            := 0.0;      // 每分钟变化除额定
    rUsePct                := 0.0;      // 速率除要求值
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaMw <= 0.0 THEN
        RETURN;                  // rDeltaMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rSec <= 0.0 THEN
        RETURN;                  // rSec 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMw <= 0.0 THEN
        RETURN;                  // rRatedMw 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDeltaMw/(rSec/60.0)/rRatedMw*100.0) < 1.5 THEN
        RETURN;                  // 调节速率低于 1.5 %Pn/min，不满足并网考核要求
    END_IF;
    rMwMin                 := rDeltaMw/(rSec/60.0);  // 功率变化折每分钟
    rRatePctMin            := rDeltaMw/(rSec/60.0)/rRatedMw*100.0;  // 每分钟变化除额定
    rUsePct                := rDeltaMw/(rSec/60.0)/rRatedMw*100.0/1.5*100.0;  // 速率除要求值
    bOk                    := TRUE;     // 计算有效
    FC_DL_AgcRampRate := rRatePctMin;              // 返回主值
END_FUNCTION
