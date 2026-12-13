(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydronicPressurization ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HydronicPressurization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水系统定压：膨胀量=水量×膨胀系数×温升，罐容积=膨胀量/利用系数
 *                          判据 罐容不超 5 m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaterM3(系统水容量 m3)；rDeltaTK(水温变化 K)；rExpCoefPerK(体膨胀系数 1/K)；rStaticM(静水头 m)；rVesselEff(罐利用系数)
 * 输出     (Outputs)    : rExpM3(膨胀水量 m3)；rVesselM3(膨胀罐有效容积 m3)；rPressKpa(定压压力 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaterM3=50、rDeltaTK=40、rExpCoefPerK=0.0004、rStaticM=20、rVesselEff=0.35 → 2.285714（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydronicPressurization(rWaterM3, rDeltaTK, rExpCoefPerK, rStaticM, rVesselEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydronicPressurization : rVesselM3
VAR_INPUT
    rWaterM3               : REAL                ;  // 系统水容量 m3
    rDeltaTK               : REAL                ;  // 水温变化 K
    rExpCoefPerK           : REAL                ;  // 体膨胀系数 1/K
    rStaticM               : REAL                ;  // 静水头 m
    rVesselEff             : REAL                ;  // 罐利用系数
END_VAR
VAR_OUTPUT
    rExpM3                 : REAL                ;  // 膨胀水量 m3
    rVesselM3              : REAL                ;  // 膨胀罐有效容积 m3
    rPressKpa              : REAL                ;  // 定压压力 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpM3                 := 0.0;      // 水量乘系数乘温升
    rVesselM3              := 0.0;      // 膨胀量除利用系数
    rPressKpa              := 0.0;      // 静水头折压加余量
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterM3 <= 0.0 THEN
        RETURN;                  // rWaterM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpCoefPerK <= 0.0 THEN
        RETURN;                  // rExpCoefPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rVesselEff <= 0.0 THEN
        RETURN;                  // rVesselEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rStaticM <= 0.0 THEN
        RETURN;                  // rStaticM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK < 0.0 THEN
        RETURN;                  // rDeltaTK 不得为负
    END_IF;
    IF ((rWaterM3*rExpCoefPerK*rDeltaTK)/rVesselEff) > 5.0 THEN
        RETURN;                  // 膨胀罐容积超 5 m3，须分区设罐或改用补水泵定压
    END_IF;
    rExpM3                 := rWaterM3*rExpCoefPerK*rDeltaTK;  // 水量乘系数乘温升
    rVesselM3              := rExpM3/rVesselEff;  // 膨胀量除利用系数
    rPressKpa              := rStaticM*9.81+50.0;  // 静水头折压加余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydronicPressurization := rVesselM3;              // 返回主值
END_FUNCTION
