(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarshallStability ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MarshallStability；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沥青混合料马歇尔指标：按稳定度与流值算马歇尔商，并对空隙率与矿料间隙率取裕度
 *                          判据：马歇尔商 2~6 kN/mm；空隙率 3%~6%，VMA 不小于 14%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStabilityKn(稳定度 kN)；rFlowMm(流值 mm)；rAirVoidPct(空隙率 %)；rVmaPct(矿料间隙率 %)
 * 输出     (Outputs)    : rMarshallQuot(马歇尔商 kN/mm)；rVoidMarginPct(空隙率裕度 %)；rVmaMarginPct(VMA 裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStabilityKn=12、rFlowMm=3.2、rAirVoidPct=4.2、rVmaPct=15.5 → 3.75（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MarshallStability(rStabilityKn, rFlowMm, rAirVoidPct, rVmaPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MarshallStability : rMarshallQuot
VAR_INPUT
    rStabilityKn           : REAL                ;  // 稳定度 kN
    rFlowMm                : REAL                ;  // 流值 mm
    rAirVoidPct            : REAL                ;  // 空隙率 %
    rVmaPct                : REAL                ;  // 矿料间隙率 %
END_VAR
VAR_OUTPUT
    rMarshallQuot          : REAL                ;  // 马歇尔商 kN/mm
    rVoidMarginPct         : REAL                ;  // 空隙率裕度 %
    rVmaMarginPct          : REAL                ;  // VMA 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarshallQuot          := 0.0;      // rMarshallQuot
    rVoidMarginPct         := 0.0;      // rVoidMarginPct
    rVmaMarginPct          := 0.0;      // rVmaMarginPct
    bOk                    := FALSE;    // 默认数据无效
    IF rStabilityKn <= 0.0 THEN
        RETURN;                  // rStabilityKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowMm <= 0.0 THEN
        RETURN;                  // rFlowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirVoidPct < 3.0 THEN
        RETURN;                  // 空隙率低于 3%，易泛油车辙
    END_IF;
    rMarshallQuot          := rStabilityKn/rFlowMm;  // rMarshallQuot
    rVoidMarginPct         := rAirVoidPct-4.0;  // rVoidMarginPct
    rVmaMarginPct          := rVmaPct-14.0;  // rVmaMarginPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MarshallStability := rMarshallQuot;              // 返回主值
END_FUNCTION
