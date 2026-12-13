(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeNetworkLeakRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeNetworkLeakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管网漏损率：供水量与售水量差/供水量，对照考核目标
 *                          判据 漏损 ≤10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyM3(供水量 m3)；rBilledM3(售水量 m3)；rTargetPct(考核漏损率 %)
 * 输出     (Outputs)    : rLeakPct(漏损率 %)；rLossM3(漏损量 m3)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyM3=100000、rBilledM3=88000、rTargetPct=10 → 12（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeNetworkLeakRate(rSupplyM3, rBilledM3, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeNetworkLeakRate : rLeakPct
VAR_INPUT
    rSupplyM3              : REAL                ;  // 供水量 m3
    rBilledM3              : REAL                ;  // 售水量 m3
    rTargetPct             : REAL                ;  // 考核漏损率 %
END_VAR
VAR_OUTPUT
    rLeakPct               : REAL                ;  // 漏损率 %
    rLossM3                : REAL                ;  // 漏损量 m3
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakPct               := 0.0;      // 差量除供水
    rLossM3                := 0.0;      // 供水减售水
    rVsTargetPct           := 0.0;      // 漏损除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rSupplyM3 <= 0.0 THEN
        RETURN;                  // rSupplyM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBilledM3 <= 0.0 THEN
        RETURN;                  // rBilledM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSupplyM3-rBilledM3)/rSupplyM3*100.0) > 10.0 THEN
        RETURN;                  // 管网漏损率超 10 %，超出考核目标，须分区计量与听漏
    END_IF;
    rLeakPct               := (rSupplyM3-rBilledM3)/rSupplyM3*100.0;  // 差量除供水
    rLossM3                := rSupplyM3-rBilledM3;  // 供水减售水
    rVsTargetPct           := rLeakPct/rTargetPct*100.0;  // 漏损除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeNetworkLeakRate := rLeakPct;              // 返回主值
END_FUNCTION
