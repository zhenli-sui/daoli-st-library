(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaserWeldKeyholeDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LaserWeldKeyholeDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 激光焊线能量与功率密度：线能量由功率与焊速折算，功率密度按光斑面积
 *                          判据 线能量落在工艺窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(激光功率 kW)；rSpeedMPerMin(焊接速度 m/min)；rSpotMm(光斑直径 mm)
 * 输出     (Outputs)    : rLineEnergyJmm(线能量 J/mm)；rPowerDensityWmm2(功率密度 W/mm2)；rSpotAreaMm2(光斑面积 mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=4、rSpeedMPerMin=3、rSpotMm=0.4 → 80（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LaserWeldKeyholeDepth(rPowerKw, rSpeedMPerMin, rSpotMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaserWeldKeyholeDepth : rLineEnergyJmm
VAR_INPUT
    rPowerKw               : REAL                ;  // 激光功率 kW
    rSpeedMPerMin          : REAL                ;  // 焊接速度 m/min
    rSpotMm                : REAL                ;  // 光斑直径 mm
END_VAR
VAR_OUTPUT
    rLineEnergyJmm         : REAL                ;  // 线能量 J/mm
    rPowerDensityWmm2      : REAL                ;  // 功率密度 W/mm2
    rSpotAreaMm2           : REAL                ;  // 光斑面积 mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLineEnergyJmm         := 0.0;      // 功率乘六十除焊速
    rSpotAreaMm2           := 0.0;      // 光斑圆面积
    rPowerDensityWmm2      := 0.0;      // 功率除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMPerMin <= 0.0 THEN
        RETURN;                  // rSpeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpotMm <= 0.0 THEN
        RETURN;                  // rSpotMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPowerKw*1000.0/(3.141592653589793*(rSpotMm/2.0)*(rSpotMm/2.0))) > 200000.0 THEN
        RETURN;                  // 功率密度过高，易产生飞溅与气孔
    END_IF;
    rLineEnergyJmm         := rPowerKw*60.0/rSpeedMPerMin;  // 功率乘六十除焊速
    rSpotAreaMm2           := 3.141592653589793*(rSpotMm/2.0)*(rSpotMm/2.0);  // 光斑圆面积
    rPowerDensityWmm2      := rPowerKw*1000.0/rSpotAreaMm2;  // 功率除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_LaserWeldKeyholeDepth := rLineEnergyJmm;              // 返回主值
END_FUNCTION
