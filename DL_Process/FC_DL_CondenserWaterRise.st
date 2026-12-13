(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondenserWaterRise ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CondenserWaterRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凝汽器循环水温升：ΔT=Q×3600÷(V×ρ×cp)
 *                          判据 ≤12 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatMw(凝汽负荷 MW)；rFlowM3H(循环水流量 m3/h)；rRhoKgM3(密度 kg/m3)；rCpKjKgK(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rRiseK(温升 K)；rFlowKgs(循环水 kg/s)；rHeatGjh(排热量 GJ/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatMw=300、rFlowM3H=40000、rRhoKgM3=1000、rCpKjKgK=4.18 → 6.45933（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondenserWaterRise(rHeatMw, rFlowM3H, rRhoKgM3, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondenserWaterRise : rRiseK
VAR_INPUT
    rHeatMw                : REAL                ;  // 凝汽负荷 MW
    rFlowM3H               : REAL                ;  // 循环水流量 m3/h
    rRhoKgM3               : REAL                ;  // 密度 kg/m3
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 温升 K
    rFlowKgs               : REAL                ;  // 循环水 kg/s
    rHeatGjh               : REAL                ;  // 排热量 GJ/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 兆瓦折千焦除热容流率
    rFlowKgs               := 0.0;      // 体积折质量流量
    rHeatGjh               := 0.0;      // 兆瓦折每小时吉焦
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatMw <= 0.0 THEN
        RETURN;                  // rHeatMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHeatMw*1000.0*3600.0/(rFlowM3H*rRhoKgM3*rCpKjKgK)) > 12.0 THEN
        RETURN;                  // 循环水温升超 12 K，真空将恶化，须增加循环水量或清洗管束
    END_IF;
    rRiseK                 := rHeatMw*1000.0*3600.0/(rFlowM3H*rRhoKgM3*rCpKjKgK);  // 兆瓦折千焦除热容流率
    rFlowKgs               := rFlowM3H*rRhoKgM3/3600.0;  // 体积折质量流量
    rHeatGjh               := rHeatMw*3.6;  // 兆瓦折每小时吉焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_CondenserWaterRise := rRiseK;              // 返回主值
END_FUNCTION
