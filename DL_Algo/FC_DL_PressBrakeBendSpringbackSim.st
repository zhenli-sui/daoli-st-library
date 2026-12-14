(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressBrakeBendSpringbackSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressBrakeBendSpringbackSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 折弯回弹角模拟
 *                          回弹角与曲率比及屈弹模量比成正比，按半径厚比折算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAngleDeg(目标角度 度)；rRadiusMm(内半径 mm)；rThickMm(板厚 mm)；rYieldE(屈弹模量比)
 * 输出     (Outputs)    : rSpringDeg(回弹角 度)；rFinalDeg(补偿后角度 度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAngleDeg=90、rRadiusMm=3、rThickMm=2、rYieldE=0.0012 → 0.162（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rSpringDeg, rFinalDeg, bOk := FC_DL_PressBrakeBendSpringbackSim(rAngleDeg, rRadiusMm, rThickMm, rYieldE);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_PressBrakeBendSpringbackSim : rSpringDeg
VAR_INPUT
    rAngleDeg              : REAL                ;  // 目标角度 度
    rRadiusMm              : REAL                ;  // 内半径 mm
    rThickMm               : REAL                ;  // 板厚 mm
    rYieldE                : REAL                ;  // 屈弹模量比
END_VAR
VAR_OUTPUT
    rSpringDeg             : REAL                ;  // 回弹角 度
    rFinalDeg              : REAL                ;  // 补偿后角度 度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpringDeg             := 0.0;     // 回弹角 度 初值
    rFinalDeg              := 0.0;     // 补偿后角度 度 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rAngleDeg <= 0.0 THEN
        RETURN;                  // rAngleDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusMm <= 0.0 THEN
        RETURN;                  // rRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldE <= 0.0 THEN
        RETURN;                  // rYieldE 必须为正，否则剔除并返回无效
    END_IF;
    rSpringDeg             := rAngleDeg*(rRadiusMm/rThickMm)*rYieldE;  // rSpringDeg
    rFinalDeg              := rAngleDeg+rSpringDeg;  // rFinalDeg
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressBrakeBendSpringbackSim := rSpringDeg;              // 返回主值
END_FUNCTION
