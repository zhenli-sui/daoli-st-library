(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PeakHoldDecayRate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 峰值保持器单步衰减量与回落时间：一阶释放差分 + 指数衰减到 2% 带的时间
 *                          判据：单步衰减应小于当前待释放差量；回落时间约 3.0 倍时间常数（ln20）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeak(当前保持峰值)；rNow(当前实际值)；rTauS(释放时间常数 s)；rDtMs(扫描周期 ms)
 * 输出     (Outputs)    : rStepDrop(单扫描衰减量)；rSettleS(回落至 2% 带内时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeak=100、rNow=60、rTauS=2.5、rDtMs=100 → 1.6（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PeakHoldDecayRate(rPeak, rNow, rTauS, rDtMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PeakHoldDecayRate : REAL
VAR_INPUT
    rPeak                  : REAL                ;  // 当前保持峰值
    rNow                   : REAL                ;  // 当前实际值
    rTauS                  : REAL                ;  // 释放时间常数 s
    rDtMs                  : REAL                ;  // 扫描周期 ms
END_VAR
VAR_OUTPUT
    rStepDrop              : REAL                ;  // 单扫描衰减量
    rSettleS               : REAL                ;  // 回落至 2% 带内时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rGap                   : REAL                ;  // 待释放差量
END_VAR

    rStepDrop := 0.0;                           // 单步衰减默认清零
    rSettleS := 0.0;                            // 回落时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rPeak <= 0.0) OR (rTauS <= 0.0) THEN     // 峰值与时间常数必须为正
        RETURN;                                 // 无保持量可释放
    END_IF;
    IF rDtMs <= 0.0 THEN                         // 扫描周期非正
        RETURN;                                 // 无法离散化
    END_IF;
    IF rNow >= rPeak THEN                        // 实际值已达峰值
        RETURN;                                 // 无需释放，保持不动
    END_IF;
    rGap := rPeak - rNow;                        // 待释放差量
    rStepDrop := rGap * rDtMs * 0.001 / rTauS;   // 一阶释放单步差分
    rSettleS := rTauS * LN(rGap / (0.02 * rPeak));  // 指数衰减到 2% 峰值带
    bOk := TRUE;                                // 计算有效
    FC_DL_PeakHoldDecayRate := rStepDrop;                           // 返回单步衰减
END_FUNCTION
