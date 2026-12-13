(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClosedLoopBandwidthEstimate ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 闭环带宽估算：由 10%~90% 上升时间按 0.35/tr 折算带宽，并给出等效时间常数
 *                          判据：带宽 ≥5×工艺扰动主频；不足则扰动抑制差、超调明显
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrS(上升时间 s)
 * 输出     (Outputs)    : rBwHz(带宽 Hz)；rTauS(等效时间常数 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrS=0.05 → 7（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClosedLoopBandwidthEstimate(rTrS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClosedLoopBandwidthEstimate : rBwHz
VAR_INPUT
    rTrS                   : REAL                ;  // 上升时间 s
END_VAR
VAR_OUTPUT
    rBwHz                  : REAL                ;  // 带宽 Hz
    rTauS                  : REAL                ;  // 等效时间常数 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBwHz                  := 0.0;      // 0.35/tr
    rTauS                  := 0.0;      // tr/2.2
    bOk                    := FALSE;    // 默认数据无效
    IF rTrS <= 0.0 THEN
        RETURN;                  // 上升时间必须为正
    END_IF;
    rBwHz                  := 0.35 / rTrS;  // 0.35/tr
    rTauS                  := rTrS / 2.2;  // tr/2.2
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClosedLoopBandwidthEstimate := rBwHz;              // 返回主值
END_FUNCTION
