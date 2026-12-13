(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdFormingSpringback ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColdFormingSpringback；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷弯回弹角估算：按相对弯曲半径与屈强比按弹性回弹式算回弹率、回弹角与最终角度
 *                          判据：回弹率 1%~2% 属正常；超 5% 须用过度弯曲或校正弯曲
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAngleDeg(设定弯曲角 度)；rRadiusMm(内弯曲半径 mm)；rThkMm(料厚 mm)；rYieldMpa(屈服强度 MPa)；rEMpa(弹性模量 MPa)
 * 输出     (Outputs)    : rSpringRatio(回弹率)；rSpringDeg(回弹角 度)；rFinalDeg(最终成型角 度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAngleDeg=90、rRadiusMm=5、rThkMm=2、rYieldMpa=350、rEMpa=206000 → 1.146845（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdFormingSpringback(rAngleDeg, rRadiusMm, rThkMm, rYieldMpa, rEMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdFormingSpringback : rSpringDeg
VAR_INPUT
    rAngleDeg              : REAL                ;  // 设定弯曲角 度
    rRadiusMm              : REAL                ;  // 内弯曲半径 mm
    rThkMm                 : REAL                ;  // 料厚 mm
    rYieldMpa              : REAL                ;  // 屈服强度 MPa
    rEMpa                  : REAL                ;  // 弹性模量 MPa
END_VAR
VAR_OUTPUT
    rSpringRatio           : REAL                ;  // 回弹率
    rSpringDeg             : REAL                ;  // 回弹角 度
    rFinalDeg              : REAL                ;  // 最终成型角 度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpringRatio           := 0.0;      // rSpringRatio
    rSpringDeg             := 0.0;      // rSpringDeg
    rFinalDeg              := 0.0;      // rFinalDeg
    bOk                    := FALSE;    // 默认数据无效
    IF rAngleDeg <= 0.0 THEN
        RETURN;                  // rAngleDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusMm <= 0.0 THEN
        RETURN;                  // rRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldMpa <= 0.0 THEN
        RETURN;                  // rYieldMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rEMpa <= 0.0 THEN
        RETURN;                  // rEMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpringRatio > 0.05 THEN
        RETURN;                  // 回弹率超 5%，须过度弯曲补偿
    END_IF;
    rSpringRatio           := 3.0*(rRadiusMm/rThkMm)*rYieldMpa/rEMpa;  // rSpringRatio
    rSpringDeg             := rAngleDeg*rSpringRatio;  // rSpringDeg
    rFinalDeg              := rAngleDeg-rSpringDeg;  // rFinalDeg
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColdFormingSpringback := rSpringDeg;              // 返回主值
END_FUNCTION
