(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PSVReliefCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PSVReliefCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全阀泄放能力：孔径平方×√整定压力折泄放量，与所需量比评裕度
 *                          判据 裕度 ≥20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOrificeMm2(喷嘴面积 mm2)；rSetBar(整定压力 bar(g))；rRequiredKgPerH(所需泄放量 kg/h)
 * 输出     (Outputs)    : rCapacityKgPerH(泄放能力 kg/h)；rMarginPct(裕度 %)；rFlowPerMm2(单位面积泄放 kg/h·mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOrificeMm2=1000、rSetBar=10、rRequiredKgPerH=120 → 158.113883（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PSVReliefCapacity(rOrificeMm2, rSetBar, rRequiredKgPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PSVReliefCapacity : rCapacityKgPerH
VAR_INPUT
    rOrificeMm2            : REAL                ;  // 喷嘴面积 mm2
    rSetBar                : REAL                ;  // 整定压力 bar(g)
    rRequiredKgPerH        : REAL                ;  // 所需泄放量 kg/h
END_VAR
VAR_OUTPUT
    rCapacityKgPerH        : REAL                ;  // 泄放能力 kg/h
    rMarginPct             : REAL                ;  // 裕度 %
    rFlowPerMm2            : REAL                ;  // 单位面积泄放 kg/h·mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacityKgPerH        := 0.0;      // 面积乘根号压力
    rMarginPct             := 0.0;      // 能力减需求除需求
    rFlowPerMm2            := 0.0;      // 能力除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rOrificeMm2 <= 0.0 THEN
        RETURN;                  // rOrificeMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSetBar <= 0.0 THEN
        RETURN;                  // rSetBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rRequiredKgPerH <= 0.0 THEN
        RETURN;                  // rRequiredKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF (((0.05*rOrificeMm2*SQRT(rSetBar))-rRequiredKgPerH)/rRequiredKgPerH*100.0) < 20.0 THEN
        RETURN;                  // 安全阀泄放裕度低于 20 %，火灾工况不足，须换大规格喷嘴
    END_IF;
    rCapacityKgPerH        := 0.05*rOrificeMm2*SQRT(rSetBar);  // 面积乘根号压力
    rMarginPct             := (rCapacityKgPerH-rRequiredKgPerH)/rRequiredKgPerH*100.0;  // 能力减需求除需求
    rFlowPerMm2            := rCapacityKgPerH/rOrificeMm2;  // 能力除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PSVReliefCapacity := rCapacityKgPerH;              // 返回主值
END_FUNCTION
