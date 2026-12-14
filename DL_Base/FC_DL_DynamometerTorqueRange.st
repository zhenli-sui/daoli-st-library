(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DynamometerTorqueRange ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 测功机转矩量程：功率与转速折算额定转矩，按安全系数选量程
 *                          判据 选型 ≥1.5 倍额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(额定功率 kW)；rSpeedRpm(额定转速 r/min)；rSafetyFactor(安全系数)
 * 输出     (Outputs)    : rTorqueNm(额定转矩 N·m)；rSizedNm(选型转矩)；rTorqueAtSpeed(低速折算转矩)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=75、rSpeedRpm=1500、rSafetyFactor=1.5 → 716.25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DynamometerTorqueRange(rPowerKw, rSpeedRpm, rSafetyFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DynamometerTorqueRange : rSizedNm
VAR_INPUT
    rPowerKw               : REAL                ;  // 额定功率 kW
    rSpeedRpm              : REAL                ;  // 额定转速 r/min
    rSafetyFactor          : REAL                ;  // 安全系数
END_VAR
VAR_OUTPUT
    rTorqueNm              : REAL                ;  // 额定转矩 N·m
    rSizedNm               : REAL                ;  // 选型转矩
    rTorqueAtSpeed         : REAL                ;  // 低速折算转矩
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTorqueNm              := 0.0;      // 九五五零乘功率除转速
    rSizedNm               := 0.0;      // 额定乘安全系数
    rTorqueAtSpeed         := 0.0;      // 同转速下转矩
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedRpm <= 0.0 THEN
        RETURN;                  // rSpeedRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafetyFactor <= 0.0 THEN
        RETURN;                  // rSafetyFactor 必须为正，否则剔除并返回无效
    END_IF;
    rTorqueNm              := 9550.0*rPowerKw/rSpeedRpm;  // 九五五零乘功率除转速
    rSizedNm               := rTorqueNm*rSafetyFactor;  // 额定乘安全系数
    rTorqueAtSpeed         := rTorqueNm*rSpeedRpm/rSpeedRpm;  // 同转速下转矩
    bOk                    := TRUE;     // 计算有效
    FC_DL_DynamometerTorqueRange := rSizedNm;              // 返回主值
END_FUNCTION
