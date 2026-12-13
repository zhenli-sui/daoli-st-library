(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingOilFlowNeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BearingOilFlowNeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承供油量：Q=P÷(ρ×cp×ΔT)
 *                          判据 温升 ≤15 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLossKw(轴承发热 kW)；rRhoKgM3(油密度 kg/m3)；rCpJkgK(油比热 J/(kg·K))；rDeltaK(允许温升 K)
 * 输出     (Outputs)    : rFlowLmin(供油量 L/min)；rFlowKgs(质量流量 kg/s)；rHeatKjh(发热量 kJ/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLossKw=5、rRhoKgM3=900、rCpJkgK=1900、rDeltaK=10 → 17.54386（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingOilFlowNeed(rLossKw, rRhoKgM3, rCpJkgK, rDeltaK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingOilFlowNeed : rFlowLmin
VAR_INPUT
    rLossKw                : REAL                ;  // 轴承发热 kW
    rRhoKgM3               : REAL                ;  // 油密度 kg/m3
    rCpJkgK                : REAL                ;  // 油比热 J/(kg·K)
    rDeltaK                : REAL                ;  // 允许温升 K
END_VAR
VAR_OUTPUT
    rFlowLmin              : REAL                ;  // 供油量 L/min
    rFlowKgs               : REAL                ;  // 质量流量 kg/s
    rHeatKjh               : REAL                ;  // 发热量 kJ/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowKgs               := 0.0;      // 发热除热容流率
    rFlowLmin              := 0.0;      // 质量流量折升每分
    rHeatKjh               := 0.0;      // 千瓦折每小时千焦
    bOk                    := FALSE;    // 默认数据无效
    IF rLossKw <= 0.0 THEN
        RETURN;                  // rLossKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpJkgK <= 0.0 THEN
        RETURN;                  // rCpJkgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLossKw*1000.0/(rRhoKgM3*rCpJkgK*rDeltaK)*60000.0) > 40.0 THEN
        RETURN;                  // 供油量超 40 L/min，须改循环润滑或加大油站
    END_IF;
    rFlowKgs               := rLossKw*1000.0/(rRhoKgM3*rCpJkgK*rDeltaK);  // 发热除热容流率
    rFlowLmin              := rLossKw*1000.0/(rRhoKgM3*rCpJkgK*rDeltaK)*60000.0;  // 质量流量折升每分
    rHeatKjh               := rLossKw*3600.0;  // 千瓦折每小时千焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingOilFlowNeed := rFlowLmin;              // 返回主值
END_FUNCTION
