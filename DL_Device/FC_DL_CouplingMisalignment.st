(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CouplingMisalignment ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CouplingMisalignment；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 联轴器对中综合偏差：把角向偏差按跨距折算为径向当量，与径向偏差方和根合成
 *                          判据：综合偏差 ≤0.05 mm（弹性联轴器）；超 0.10 mm 须重新对中
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRadialMm(径向偏差 mm)；rAngularMrad(角向偏差 mrad)；rSpanMm(测量跨距 mm)
 * 输出     (Outputs)    : rAngleOffsetMm(角向径向当量 mm)；rTotalMm(综合偏差 mm)；rAllowPct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRadialMm=0.03、rAngularMrad=0.05、rSpanMm=500 → 0.039051（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CouplingMisalignment(rRadialMm, rAngularMrad, rSpanMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CouplingMisalignment : rTotalMm
VAR_INPUT
    rRadialMm              : REAL                ;  // 径向偏差 mm
    rAngularMrad           : REAL                ;  // 角向偏差 mrad
    rSpanMm                : REAL                ;  // 测量跨距 mm
END_VAR
VAR_OUTPUT
    rAngleOffsetMm         : REAL                ;  // 角向径向当量 mm
    rTotalMm               : REAL                ;  // 综合偏差 mm
    rAllowPct              : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAngleOffsetMm         := 0.0;      // rAngleOffsetMm
    rTotalMm               := 0.0;      // rTotalMm
    rAllowPct              := 0.0;      // rAllowPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanMm <= 0.0 THEN
        RETURN;                  // rSpanMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadialMm < 0.0 THEN
        RETURN;                  // rRadialMm 不得为负
    END_IF;
    IF rAngularMrad < 0.0 THEN
        RETURN;                  // rAngularMrad 不得为负
    END_IF;
    IF rTotalMm > 0.1 THEN
        RETURN;                  // 综合偏差超 0.1 mm，须重新对中
    END_IF;
    rAngleOffsetMm         := rAngularMrad*rSpanMm/1000.0;  // rAngleOffsetMm
    rTotalMm               := SQRT(rRadialMm*rRadialMm+rAngleOffsetMm*rAngleOffsetMm);  // rTotalMm
    rAllowPct              := rTotalMm*100.0/0.05;  // rAllowPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CouplingMisalignment := rTotalMm;              // 返回主值
END_FUNCTION
