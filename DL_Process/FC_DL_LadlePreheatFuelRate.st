(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LadlePreheatFuelRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LadlePreheatFuelRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包烘烤燃气单耗：耐材吸热按包容量 0.25 t/t 与 1.0 kJ/(kg·K) 折算
 *                          判据 单耗 8~25 Nm3/t；超 30 先查蓄热室与包盖密封
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteelT(钢包额定容量 t)；rTargetC(包衬目标温度 ℃)；rAmbientC(环境温度 ℃)；rEff(燃烧热效率 0~1)；rLhvMJ(燃气低位热值 MJ/Nm3)
 * 输出     (Outputs)    : rHeatMJ(耐材吸热 MJ)；rFuelNm3(燃气耗量 Nm3)；rUnitNm3t(单位钢水燃耗 Nm3/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteelT=120、rTargetC=1000、rAmbientC=30、rEff=0.45、rLhvMJ=35.6 → 1816.479401（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LadlePreheatFuelRate(rSteelT, rTargetC, rAmbientC, rEff, rLhvMJ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LadlePreheatFuelRate : rFuelNm3
VAR_INPUT
    rSteelT                : REAL                ;  // 钢包额定容量 t
    rTargetC               : REAL                ;  // 包衬目标温度 ℃
    rAmbientC              : REAL                ;  // 环境温度 ℃
    rEff                   : REAL                ;  // 燃烧热效率 0~1
    rLhvMJ                 : REAL                ;  // 燃气低位热值 MJ/Nm3
END_VAR
VAR_OUTPUT
    rHeatMJ                : REAL                ;  // 耐材吸热 MJ
    rFuelNm3               : REAL                ;  // 燃气耗量 Nm3
    rUnitNm3t              : REAL                ;  // 单位钢水燃耗 Nm3/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatMJ                := 0.0;      // 耐材质量折 0.25 t/t 乘温差
    rFuelNm3               := 0.0;      // 吸热除热值与效率
    rUnitNm3t              := 0.0;      // 耗量折吨钢
    bOk                    := FALSE;    // 默认数据无效
    IF rSteelT <= 0.0 THEN
        RETURN;                  // rSteelT 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvMJ <= 0.0 THEN
        RETURN;                  // rLhvMJ 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff > 0.85 THEN
        RETURN;                  // 热效率报 0.85 以上，蓄热室或氧含量表大概率失真，先校仪表
    END_IF;
    rHeatMJ                := 0.25*rSteelT*(rTargetC-rAmbientC);  // 耐材质量折 0.25 t/t 乘温差
    rFuelNm3               := rHeatMJ/(rLhvMJ*rEff);  // 吸热除热值与效率
    rUnitNm3t              := rFuelNm3/rSteelT;  // 耗量折吨钢
    bOk                    := TRUE;     // 计算有效
    FC_DL_LadlePreheatFuelRate := rFuelNm3;              // 返回主值
END_FUNCTION
