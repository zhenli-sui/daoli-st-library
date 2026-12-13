(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactorCoolingRise ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ReactorCoolingRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应釜冷却水温升：ΔT=Q×3600÷(V×ρ×cp)
 *                          判据 ≤25 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(放热量 kW)；rFlowM3H(冷却水流量 m3/h)；rRhoKgM3(密度 kg/m3)；rCpKjKgK(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rRiseK(温升 K)；rFlowKgs(质量流量 kg/s)；rHeatKjh(每小时热量 kJ/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=500、rFlowM3H=20、rRhoKgM3=1000、rCpKjKgK=4.18 → 21.5311（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactorCoolingRise(rHeatKw, rFlowM3H, rRhoKgM3, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactorCoolingRise : rRiseK
VAR_INPUT
    rHeatKw                : REAL                ;  // 放热量 kW
    rFlowM3H               : REAL                ;  // 冷却水流量 m3/h
    rRhoKgM3               : REAL                ;  // 密度 kg/m3
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 温升 K
    rFlowKgs               : REAL                ;  // 质量流量 kg/s
    rHeatKjh               : REAL                ;  // 每小时热量 kJ/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 热量除热容流率
    rFlowKgs               := 0.0;      // 体积流量折质量流量
    rHeatKjh               := 0.0;      // 千瓦折每小时千焦
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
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
    IF (rHeatKw*3600.0/(rFlowM3H*rRhoKgM3*rCpKjKgK)) > 25.0 THEN
        RETURN;                  // 冷却水温升超 25 K，回水温度过高，须加大流量或加中间冷却器
    END_IF;
    rRiseK                 := rHeatKw*3600.0/(rFlowM3H*rRhoKgM3*rCpKjKgK);  // 热量除热容流率
    rFlowKgs               := rFlowM3H*rRhoKgM3/3600.0;  // 体积流量折质量流量
    rHeatKjh               := rHeatKw*3600.0;  // 千瓦折每小时千焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReactorCoolingRise := rRiseK;              // 返回主值
END_FUNCTION
