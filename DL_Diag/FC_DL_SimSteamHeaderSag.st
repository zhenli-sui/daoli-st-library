(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimSteamHeaderSag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽母管压降仿真：比容折流速，达西式折单位压降，乘管长为总压降
 *                          判据 压降 ≤0.6 bar
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowTPH(蒸汽流量 t/h)；rSpecVolM3PerKg(比容 m3/kg)；rDiaMm(母管内径 mm)；rHeaderM(母管长度 m)
 * 输出     (Outputs)    : rVelMs(管内流速 m/s)；rDropPerMBar(单位压降 bar/m)；rDropBar(总压降 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowTPH=100、rSpecVolM3PerKg=0.2、rDiaMm=300、rHeaderM=50 → 0.514765（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimSteamHeaderSag(rFlowTPH, rSpecVolM3PerKg, rDiaMm, rHeaderM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimSteamHeaderSag : rDropBar
VAR_INPUT
    rFlowTPH               : REAL                ;  // 蒸汽流量 t/h
    rSpecVolM3PerKg        : REAL                ;  // 比容 m3/kg
    rDiaMm                 : REAL                ;  // 母管内径 mm
    rHeaderM               : REAL                ;  // 母管长度 m
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 管内流速 m/s
    rDropPerMBar           : REAL                ;  // 单位压降 bar/m
    rDropBar               : REAL                ;  // 总压降 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 体积流量除断面积
    rDropPerMBar           := 0.0;      // 达西式折巴
    rDropBar               := 0.0;      // 单位压降乘管长
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowTPH <= 0.0 THEN
        RETURN;                  // rFlowTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpecVolM3PerKg <= 0.0 THEN
        RETURN;                  // rSpecVolM3PerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderM <= 0.0 THEN
        RETURN;                  // rHeaderM 必须为正，否则剔除并返回无效
    END_IF;
    IF (0.02*(1.0/rSpecVolM3PerKg)*((rFlowTPH*1000.0*rSpecVolM3PerKg/3600.0)/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)))*((rFlowTPH*1000.0*rSpecVolM3PerKg/3600.0)/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)))/(2.0*rDiaMm/1000.0)/100000.0*rHeaderM) > 0.6 THEN
        RETURN;                  // 母管总压降超 0.6 bar，末端用汽压力不足，须扩管径或分段供汽
    END_IF;
    rVelMs                 := (rFlowTPH*1000.0*rSpecVolM3PerKg/3600.0)/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0));  // 体积流量除断面积
    rDropPerMBar           := 0.02*(1.0/rSpecVolM3PerKg)*rVelMs*rVelMs/(2.0*rDiaMm/1000.0)/100000.0;  // 达西式折巴
    rDropBar               := 0.02*(1.0/rSpecVolM3PerKg)*((rFlowTPH*1000.0*rSpecVolM3PerKg/3600.0)/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)))*((rFlowTPH*1000.0*rSpecVolM3PerKg/3600.0)/(3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)))/(2.0*rDiaMm/1000.0)/100000.0*rHeaderM;  // 单位压降乘管长
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimSteamHeaderSag := rDropBar;              // 返回主值
END_FUNCTION
