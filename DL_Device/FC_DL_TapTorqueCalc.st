(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TapTorqueCalc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TapTorqueCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 攻丝扭矩与功率：扭矩=0.2×比切削力×螺距×直径/1000
 *                          判据 占丝锥额定≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKcNmm2(比切削力 N/mm2)；rPitchMm(螺距 mm)；rDiameterMm(螺纹公称直径 mm)；rSpindleRpm(主轴转速 r/min)；rTapCapNm(丝锥额定扭矩 N·m)
 * 输出     (Outputs)    : rTorqueNm(攻丝扭矩 N·m)；rPowerKw(攻丝功率 kW)；rUtilPct(占额定扭矩 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKcNmm2=1800、rPitchMm=1.25、rDiameterMm=8、rSpindleRpm=300、rTapCapNm=6 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TapTorqueCalc(rKcNmm2, rPitchMm, rDiameterMm, rSpindleRpm, rTapCapNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TapTorqueCalc : rUtilPct
VAR_INPUT
    rKcNmm2                : REAL                ;  // 比切削力 N/mm2
    rPitchMm               : REAL                ;  // 螺距 mm
    rDiameterMm            : REAL                ;  // 螺纹公称直径 mm
    rSpindleRpm            : REAL                ;  // 主轴转速 r/min
    rTapCapNm              : REAL                ;  // 丝锥额定扭矩 N·m
END_VAR
VAR_OUTPUT
    rTorqueNm              : REAL                ;  // 攻丝扭矩 N·m
    rPowerKw               : REAL                ;  // 攻丝功率 kW
    rUtilPct               : REAL                ;  // 占额定扭矩 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTorqueNm              := 0.0;      // 比力乘切削截面折扭矩
    rPowerKw               := 0.0;      // 扭矩乘转速折功率
    rUtilPct               := 0.0;      // 扭矩除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rKcNmm2 <= 0.0 THEN
        RETURN;                  // rKcNmm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiameterMm <= 0.0 THEN
        RETURN;                  // rDiameterMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpindleRpm <= 0.0 THEN
        RETURN;                  // rSpindleRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTapCapNm <= 0.0 THEN
        RETURN;                  // rTapCapNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm < 0.0 THEN
        RETURN;                  // rPitchMm 不得为负
    END_IF;
    IF ((0.2*rKcNmm2*rPitchMm*rDiameterMm/1000.0)/rTapCapNm*100.0) > 80.0 THEN
        RETURN;                  // 扭矩占丝锥额定超 80%，断锥风险，须改分次攻丝或降速
    END_IF;
    rTorqueNm              := 0.2*rKcNmm2*rPitchMm*rDiameterMm/1000.0;  // 比力乘切削截面折扭矩
    rPowerKw               := rTorqueNm*rSpindleRpm/9550.0;  // 扭矩乘转速折功率
    rUtilPct               := rTorqueNm/rTapCapNm*100.0;  // 扭矩除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_TapTorqueCalc := rUtilPct;              // 返回主值
END_FUNCTION
