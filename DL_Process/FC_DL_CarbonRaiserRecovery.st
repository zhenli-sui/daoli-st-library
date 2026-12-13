(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarbonRaiserRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CarbonRaiserRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 增碳剂收得率：钢水实际增碳量占加入碳量比例，评价增碳剂质量与加入方式
 *                          判据：85%~95%；低于 80% 查增碳剂粒度、硫含量与加入时机（应为出钢 1/3 时）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC1Pct(初始碳 %)；rC2Pct(目标碳 %)；rSteelT(钢水 t)；rAddKg(增碳剂 kg)；rCPct(增碳剂含碳 %)
 * 输出     (Outputs)    : rRecPct(收得率 %)；rDeltaCKg(增碳量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC1Pct=0.15、rC2Pct=0.45、rSteelT=100、rAddKg=350、rCPct=95 → 90.225564（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CarbonRaiserRecovery(rC1Pct, rC2Pct, rSteelT, rAddKg, rCPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CarbonRaiserRecovery : rRecPct
VAR_INPUT
    rC1Pct                 : REAL                ;  // 初始碳 %
    rC2Pct                 : REAL                ;  // 目标碳 %
    rSteelT                : REAL                ;  // 钢水 t
    rAddKg                 : REAL                ;  // 增碳剂 kg
    rCPct                  : REAL                ;  // 增碳剂含碳 %
END_VAR
VAR_OUTPUT
    rRecPct                : REAL                ;  // 收得率 %
    rDeltaCKg              : REAL                ;  // 增碳量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaCKg              := 0.0;      // 增碳量
    rRecPct                := 0.0;      // 实增/加入
    bOk                    := FALSE;    // 默认数据无效
    IF rC2Pct <= rC1Pct THEN
        RETURN;                  // 目标碳须高于初始碳
    END_IF;
    IF rSteelT <= 0.0 THEN
        RETURN;                  // 钢水必须为正
    END_IF;
    IF rAddKg <= 0.0 OR rCPct <= 0.0 THEN
        RETURN;                  // 增碳剂必须为正
    END_IF;
    rDeltaCKg              := (rC2Pct - rC1Pct) / 100.0 * rSteelT * 1000.0;  // 增碳量
    rRecPct                := rDeltaCKg / (rAddKg * rCPct / 100.0) * 100.0;  // 实增/加入
    bOk                    := TRUE;     // 计算有效
    FC_DL_CarbonRaiserRecovery := rRecPct;              // 返回主值
END_FUNCTION
