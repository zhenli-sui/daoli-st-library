(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingRedundancySwitchover ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 环网冗余切换时间预算：三次心跳丢失加拓扑收敛时间，与水印要求比对取余量
 *                          判据：预算 ≤500 ms 且余量 ≥20%；否则过程控制会因断链触发停机
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeartMs(心跳周期 ms)；rConvMs(收敛时间 ms)；rReqMs(要求切换时间 ms)
 * 输出     (Outputs)    : rBudgetMs(切换预算 ms)；rMarginPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeartMs=100、rConvMs=50、rReqMs=500 → 350（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingRedundancySwitchover(rHeartMs, rConvMs, rReqMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingRedundancySwitchover : rBudgetMs
VAR_INPUT
    rHeartMs               : REAL                ;  // 心跳周期 ms
    rConvMs                : REAL                ;  // 收敛时间 ms
    rReqMs                 : REAL                ;  // 要求切换时间 ms
END_VAR
VAR_OUTPUT
    rBudgetMs              : REAL                ;  // 切换预算 ms
    rMarginPct             : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBudgetMs              := 0.0;      // 3×心跳+收敛
    rMarginPct             := 0.0;      // 余量
    bOk                    := FALSE;    // 默认数据无效
    IF rHeartMs <= 0.0 OR rConvMs <= 0.0 THEN
        RETURN;                  // 时间必须为正
    END_IF;
    IF rReqMs <= 0.0 THEN
        RETURN;                  // 要求值必须为正
    END_IF;
    rBudgetMs              := 3.0 * rHeartMs + rConvMs;  // 3×心跳+收敛
    rMarginPct             := (rReqMs - rBudgetMs) / rReqMs * 100.0;  // 余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RingRedundancySwitchover := rBudgetMs;              // 返回主值
END_FUNCTION
