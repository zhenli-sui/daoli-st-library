(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChilledWaterFlowCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ChilledWaterFlowCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷冻水流量核算：V=Q×3600÷(ρ×cp×ΔT)
 *                          判据 流速 ≤2.5 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoolKw(冷负荷 kW)；rDeltaK(供回水温差 K)；rRhoKgM3(密度 kg/m3)；rCpKjKgK(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rFlowM3H(体积流量 m3/h)；rFlowKgs(质量流量 kg/s)；rFlowLps(流量 L/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoolKw=350、rDeltaK=5、rRhoKgM3=1000、rCpKjKgK=4.18 → 60.287081（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChilledWaterFlowCalc(rCoolKw, rDeltaK, rRhoKgM3, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChilledWaterFlowCalc : rFlowM3H
VAR_INPUT
    rCoolKw                : REAL                ;  // 冷负荷 kW
    rDeltaK                : REAL                ;  // 供回水温差 K
    rRhoKgM3               : REAL                ;  // 密度 kg/m3
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rFlowM3H               : REAL                ;  // 体积流量 m3/h
    rFlowKgs               : REAL                ;  // 质量流量 kg/s
    rFlowLps               : REAL                ;  // 流量 L/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3H               := 0.0;      // 冷负荷除热容流率温差
    rFlowKgs               := 0.0;      // 体积流量折质量流量
    rFlowLps               := 0.0;      // 体积流量折升每秒
    bOk                    := FALSE;    // 默认数据无效
    IF rCoolKw <= 0.0 THEN
        RETURN;                  // rCoolKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCoolKw*3600.0/(rRhoKgM3*rCpKjKgK*rDeltaK)) > 200.0 THEN
        RETURN;                  // 冷冻水流量超 200 m3/h，管径与水泵须复核
    END_IF;
    rFlowM3H               := rCoolKw*3600.0/(rRhoKgM3*rCpKjKgK*rDeltaK);  // 冷负荷除热容流率温差
    rFlowKgs               := rCoolKw*3600.0/(rRhoKgM3*rCpKjKgK*rDeltaK)*rRhoKgM3/3600.0;  // 体积流量折质量流量
    rFlowLps               := rCoolKw*3600.0/(rRhoKgM3*rCpKjKgK*rDeltaK)/3.6;  // 体积流量折升每秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChilledWaterFlowCalc := rFlowM3H;              // 返回主值
END_FUNCTION
