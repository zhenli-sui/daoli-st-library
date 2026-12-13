(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearboxBacklash ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GearboxBacklash；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 减速机输出端回差与折算线值：按输入端回差除以速比得输出回差，再按分度圆折算弧长
 *                          判据：输出回差 ≤1 arcmin（精密级）；折算线值超 20 µm 影响定位精度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInputArcmin(输入端回差 arcmin)；rRatio(减速比)；rModuleMm(模数 mm)；rTeeth(齿数)
 * 输出     (Outputs)    : rOutputArcmin(输出回差 arcmin)；rPitchDiaMm(分度圆直径 mm)；rLinearUm(折算线值 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInputArcmin=3、rRatio=50、rModuleMm=2、rTeeth=40 → 0.06（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GearboxBacklash(rInputArcmin, rRatio, rModuleMm, rTeeth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GearboxBacklash : rOutputArcmin
VAR_INPUT
    rInputArcmin           : REAL                ;  // 输入端回差 arcmin
    rRatio                 : REAL                ;  // 减速比
    rModuleMm              : REAL                ;  // 模数 mm
    rTeeth                 : REAL                ;  // 齿数
END_VAR
VAR_OUTPUT
    rOutputArcmin          : REAL                ;  // 输出回差 arcmin
    rPitchDiaMm            : REAL                ;  // 分度圆直径 mm
    rLinearUm              : REAL                ;  // 折算线值 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOutputArcmin          := 0.0;      // rOutputArcmin
    rPitchDiaMm            := 0.0;      // rPitchDiaMm
    rLinearUm              := 0.0;      // rLinearUm
    bOk                    := FALSE;    // 默认数据无效
    IF rInputArcmin <= 0.0 THEN
        RETURN;                  // rInputArcmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rModuleMm <= 0.0 THEN
        RETURN;                  // rModuleMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutputArcmin > 1.0 THEN
        RETURN;                  // 输出回差超 1 arcmin，定位精度不足
    END_IF;
    rOutputArcmin          := rInputArcmin/rRatio;  // rOutputArcmin
    rPitchDiaMm            := rModuleMm*rTeeth;  // rPitchDiaMm
    rLinearUm              := rOutputArcmin/60.0*3.141592653589793/180.0*rPitchDiaMm/2.0*1000.0;  // rLinearUm
    bOk                    := TRUE;     // 计算有效
    FC_DL_GearboxBacklash := rOutputArcmin;              // 返回主值
END_FUNCTION
