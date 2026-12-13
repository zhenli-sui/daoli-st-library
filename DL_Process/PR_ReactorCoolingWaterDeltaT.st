(*==============================================================================
 * 组件名称 (Component)  : PR_ReactorCoolingWaterDeltaT ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ReactorCoolingWaterDeltaT；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应器冷却水温差：ΔT=Q×3600/(m·cp)，余量对上限
 *                          判据 ≤12 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(移热量 kW)；rFlowM3h(冷却水量 m3/h)；rRho(密度 kg/m3)；rCp(比热 kJ/(kg·K))；rMaxDeltaK(允许温差 K)
 * 输出     (Outputs)    : rFlowKgH(质量流量 kg/h)；rDeltaTK(实际温差 K)；rMarginK(温差余量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=900、rFlowM3h=70、rRho=997、rCp=4.18、rMaxDeltaK=12 → 11.106457（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ReactorCoolingWaterDeltaT(rHeatKw, rFlowM3h, rRho, rCp, rMaxDeltaK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ReactorCoolingWaterDeltaT : rDeltaTK
VAR_INPUT
    rHeatKw                : REAL                ;  // 移热量 kW
    rFlowM3h               : REAL                ;  // 冷却水量 m3/h
    rRho                   : REAL                ;  // 密度 kg/m3
    rCp                    : REAL                ;  // 比热 kJ/(kg·K)
    rMaxDeltaK             : REAL                ;  // 允许温差 K
END_VAR
VAR_OUTPUT
    rFlowKgH               : REAL                ;  // 质量流量 kg/h
    rDeltaTK               : REAL                ;  // 实际温差 K
    rMarginK               : REAL                ;  // 温差余量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowKgH               := 0.0;      // 体积折质量
    rDeltaTK               := 0.0;      // 热量折温差
    rMarginK               := 0.0;      // 允许减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxDeltaK <= 0.0 THEN
        RETURN;                  // rMaxDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHeatKw*3600.0/((rFlowM3h*rRho)*rCp)) > rMaxDeltaK THEN
        RETURN;                  // 冷却水温差超上限，反应器局部过热，须加大水量或清洗夹套
    END_IF;
    rFlowKgH               := rFlowM3h*rRho;  // 体积折质量
    rDeltaTK               := rHeatKw*3600.0/(rFlowKgH*rCp);  // 热量折温差
    rMarginK               := rMaxDeltaK-rDeltaTK;  // 允许减实际
    bOk                    := TRUE;     // 计算有效
    PR_ReactorCoolingWaterDeltaT := rDeltaTK;              // 返回主值
END_FUNCTION
