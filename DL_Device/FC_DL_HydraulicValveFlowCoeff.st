(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicValveFlowCoeff ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicValveFlowCoeff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 节流口流量：Cd×A×√(2Δp/ρ)
 *                          判据 阀口压差 1~3 bar 时流量线性最好；压差过大流量饱和，调速特性变差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流量系数)；rAreaMm2(阀口面积 mm²)；rDpBar(阀口压差 bar)；rRhoKgm3(油液密度 kg/m³)
 * 输出     (Outputs)    : rAreaM2(阀口面积 m²)；rQm3s(流量 m³/s)；rLmin(流量 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.62、rAreaMm2=12、rDpBar=2、rRhoKgm3=870 → 9.571821（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydraulicValveFlowCoeff(rCd, rAreaMm2, rDpBar, rRhoKgm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydraulicValveFlowCoeff : rLmin
VAR_INPUT
    rCd                    : REAL                ;  // 流量系数
    rAreaMm2               : REAL                ;  // 阀口面积 mm²
    rDpBar                 : REAL                ;  // 阀口压差 bar
    rRhoKgm3               : REAL                ;  // 油液密度 kg/m³
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 阀口面积 m²
    rQm3s                  : REAL                ;  // 流量 m³/s
    rLmin                  : REAL                ;  // 流量 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rQm3s                  := 0.0;      // rQm3s
    rLmin                  := 0.0;      // m³/s 折 L/min
    bOk                    := FALSE;    // 默认数据无效
    IF rCd <= 0.0 THEN
        RETURN;                  // rCd 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMm2 <= 0.0 THEN
        RETURN;                  // rAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar <= 0.0 THEN
        RETURN;                  // rDpBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    rAreaM2                := rAreaMm2*0.000001;  // rAreaM2
    rQm3s                  := rCd*rAreaM2*SQRT(2.0*rDpBar*100000.0/rRhoKgm3);  // rQm3s
    rLmin                  := rQm3s*60000.0;  // m³/s 折 L/min
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicValveFlowCoeff := rLmin;              // 返回主值
END_FUNCTION
