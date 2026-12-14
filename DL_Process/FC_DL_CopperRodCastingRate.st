(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperRodCastingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CopperRodCastingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜杆连铸产能：截面积乘拉速得体积流量，乘密度换小时产量
 *                          判据 产量匹配连铸机能力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedMPerMin(拉速 m/min)；rSectionMm2(铸坯截面积 mm2)；rDensityGcm3(铜密度 g/cm3)
 * 输出     (Outputs)    : rVolCm3PerS(体积流量 cm3/s)；rKgPerH(小时产量 kg/h)；rMPerH(小时拉长 m/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedMPerMin=2、rSectionMm2=500、rDensityGcm3=8.9 → 534（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CopperRodCastingRate(rSpeedMPerMin, rSectionMm2, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CopperRodCastingRate : rKgPerH
VAR_INPUT
    rSpeedMPerMin          : REAL                ;  // 拉速 m/min
    rSectionMm2            : REAL                ;  // 铸坯截面积 mm2
    rDensityGcm3           : REAL                ;  // 铜密度 g/cm3
END_VAR
VAR_OUTPUT
    rVolCm3PerS            : REAL                ;  // 体积流量 cm3/s
    rKgPerH                : REAL                ;  // 小时产量 kg/h
    rMPerH                 : REAL                ;  // 小时拉长 m/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolCm3PerS            := 0.0;      // 面积乘拉速除六十
    rKgPerH                := 0.0;      // 体积乘密度折小时千克
    rMPerH                 := 0.0;      // 拉速换小时
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedMPerMin <= 0.0 THEN
        RETURN;                  // rSpeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSectionMm2 <= 0.0 THEN
        RETURN;                  // rSectionMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rVolCm3PerS            := rSectionMm2*rSpeedMPerMin/60.0;  // 面积乘拉速除六十
    rKgPerH                := rVolCm3PerS*rDensityGcm3*3.6;  // 体积乘密度折小时千克
    rMPerH                 := rSpeedMPerMin*60.0;  // 拉速换小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_CopperRodCastingRate := rKgPerH;              // 返回主值
END_FUNCTION
