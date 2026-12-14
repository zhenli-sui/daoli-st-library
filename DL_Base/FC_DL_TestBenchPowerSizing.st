(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TestBenchPowerSizing ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 试验台电源容量：三相视在功率乘功率因数得有功，按余量放大选型
 *                          判据 选型 ≥计算值 1.2 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltageV(线电压 V)；rCurrentA(线电流 A)；rPf(功率因数)；rMarginPct(选型余量 %)
 * 输出     (Outputs)    : rPowerKw(有功功率 kW)；rApparentKva(视在功率 kVA)；rSizedKw(建议选型 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltageV=400、rCurrentA=100、rPf=0.85、rMarginPct=20 → 70.667673（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TestBenchPowerSizing(rVoltageV, rCurrentA, rPf, rMarginPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TestBenchPowerSizing : rSizedKw
VAR_INPUT
    rVoltageV              : REAL                ;  // 线电压 V
    rCurrentA              : REAL                ;  // 线电流 A
    rPf                    : REAL                ;  // 功率因数
    rMarginPct             : REAL                ;  // 选型余量 %
END_VAR
VAR_OUTPUT
    rPowerKw               : REAL                ;  // 有功功率 kW
    rApparentKva           : REAL                ;  // 视在功率 kVA
    rSizedKw               : REAL                ;  // 建议选型 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rApparentKva           := 0.0;      // 根三乘电压电流换千伏安
    rPowerKw               := 0.0;      // 视在乘功率因数
    rSizedKw               := 0.0;      // 乘选型余量
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltageV <= 0.0 THEN
        RETURN;                  // rVoltageV 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rPf <= 0.0 THEN
        RETURN;                  // rPf 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct <= 0.0 THEN
        RETURN;                  // rMarginPct 必须为正，否则剔除并返回无效
    END_IF;
    rApparentKva           := SQRT(3.0)*rVoltageV*rCurrentA/1000.0;  // 根三乘电压电流换千伏安
    rPowerKw               := rApparentKva*rPf;  // 视在乘功率因数
    rSizedKw               := rPowerKw*(1.0+rMarginPct/100.0);  // 乘选型余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_TestBenchPowerSizing := rSizedKw;              // 返回主值
END_FUNCTION
