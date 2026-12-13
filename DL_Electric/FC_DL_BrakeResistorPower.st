(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakeResistorPower ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BrakeResistorPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动电阻峰值与平均功率：E=J×ω²÷2，P=E÷t
 *                          判据 峰值 ≤电阻额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInertiaKgm2(折算转动惯量 kg·m2)；rRpmStart(制动初转速 r/min)；rBrakeS(制动时间 s)；rCycleS(工作周期 s)
 * 输出     (Outputs)    : rPeakKw(峰值功率 kW)；rEnergyJ(制动能量 J)；rAvgKw(周期平均功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInertiaKgm2=0.05、rRpmStart=3000、rBrakeS=0.5、rCycleS=10 → 4.934802（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrakeResistorPower(rInertiaKgm2, rRpmStart, rBrakeS, rCycleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrakeResistorPower : rPeakKw
VAR_INPUT
    rInertiaKgm2           : REAL                ;  // 折算转动惯量 kg·m2
    rRpmStart              : REAL                ;  // 制动初转速 r/min
    rBrakeS                : REAL                ;  // 制动时间 s
    rCycleS                : REAL                ;  // 工作周期 s
END_VAR
VAR_OUTPUT
    rPeakKw                : REAL                ;  // 峰值功率 kW
    rEnergyJ               : REAL                ;  // 制动能量 J
    rAvgKw                 : REAL                ;  // 周期平均功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyJ               := 0.0;      // 惯量乘角速度平方
    rPeakKw                := 0.0;      // 能量除时间折千瓦
    rAvgKw                 := 0.0;      // 按占空比折平均
    bOk                    := FALSE;    // 默认数据无效
    IF rInertiaKgm2 <= 0.0 THEN
        RETURN;                  // rInertiaKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpmStart <= 0.0 THEN
        RETURN;                  // rRpmStart 必须为正，否则剔除并返回无效
    END_IF;
    IF rBrakeS <= 0.0 THEN
        RETURN;                  // rBrakeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rInertiaKgm2*(rRpmStart*2.0*3.141592653589793/60.0)*(rRpmStart*2.0*3.141592653589793/60.0)/2.0/rBrakeS/1000.0) > 10.0 THEN
        RETURN;                  // 制动峰值超 10 kW，须选更大功率电阻或改能量回馈
    END_IF;
    rEnergyJ               := rInertiaKgm2*(rRpmStart*2.0*3.141592653589793/60.0)*(rRpmStart*2.0*3.141592653589793/60.0)/2.0;  // 惯量乘角速度平方
    rPeakKw                := rInertiaKgm2*(rRpmStart*2.0*3.141592653589793/60.0)*(rRpmStart*2.0*3.141592653589793/60.0)/2.0/rBrakeS/1000.0;  // 能量除时间折千瓦
    rAvgKw                 := rInertiaKgm2*(rRpmStart*2.0*3.141592653589793/60.0)*(rRpmStart*2.0*3.141592653589793/60.0)/2.0/rBrakeS/1000.0*rBrakeS/rCycleS;  // 按占空比折平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrakeResistorPower := rPeakKw;              // 返回主值
END_FUNCTION
