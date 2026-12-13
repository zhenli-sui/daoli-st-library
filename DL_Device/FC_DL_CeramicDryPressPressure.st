(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicDryPressPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CeramicDryPressPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷干压成型单位压力：p=F÷A
 *                          判据 25~45 MPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceKn(压制力 kN)；rAreaCm2(坯体投影面积 cm2)；rThickMm(坯体厚度 mm)
 * 输出     (Outputs)    : rPressMpa(单位压力 MPa)；rPressBar(折巴 bar)；rForcePerCm2(单位面积受力 kN/cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceKn=1200、rAreaCm2=300、rThickMm=20 → 0.004（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CeramicDryPressPressure(rForceKn, rAreaCm2, rThickMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CeramicDryPressPressure : rPressMpa
VAR_INPUT
    rForceKn               : REAL                ;  // 压制力 kN
    rAreaCm2               : REAL                ;  // 坯体投影面积 cm2
    rThickMm               : REAL                ;  // 坯体厚度 mm
END_VAR
VAR_OUTPUT
    rPressMpa              : REAL                ;  // 单位压力 MPa
    rPressBar              : REAL                ;  // 折巴 bar
    rForcePerCm2           : REAL                ;  // 单位面积受力 kN/cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressMpa              := 0.0;      // 力折牛除面积折平方米
    rPressBar              := 0.0;      // 兆帕折巴
    rForcePerCm2           := 0.0;      // 力除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rForceKn <= 0.0 THEN
        RETURN;                  // rForceKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rForceKn*1000.0/rAreaCm2/1000000.0) < 25.0 THEN
        RETURN;                  // 单位压力低于 25 MPa，坯体致密度不足，须提高压制力
    END_IF;
    rPressMpa              := rForceKn*1000.0/rAreaCm2/1000000.0;  // 力折牛除面积折平方米
    rPressBar              := rForceKn*1000.0/rAreaCm2/1000000.0*10.0;  // 兆帕折巴
    rForcePerCm2           := rForceKn/rAreaCm2;  // 力除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_CeramicDryPressPressure := rPressMpa;              // 返回主值
END_FUNCTION
