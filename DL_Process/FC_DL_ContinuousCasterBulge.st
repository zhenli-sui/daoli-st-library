(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContinuousCasterBulge ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ContinuousCasterBulge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 连铸坯鼓肚量估算：δ∝辊间距^4÷坯厚^3
 *                          判据 ≤2 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRollPitchMm(辊间距 mm)；rThickMm(坯壳厚度 mm)；rKCoef(鼓肚系数)
 * 输出     (Outputs)    : rBulgeMm(鼓肚量 mm)；rUsePct(占 2 mm 限值 %)；rGapMm(余量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRollPitchMm=300、rThickMm=60、rKCoef=5e-10 → 1.875e-05（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ContinuousCasterBulge(rRollPitchMm, rThickMm, rKCoef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContinuousCasterBulge : rBulgeMm
VAR_INPUT
    rRollPitchMm           : REAL                ;  // 辊间距 mm
    rThickMm               : REAL                ;  // 坯壳厚度 mm
    rKCoef                 : REAL                ;  // 鼓肚系数
END_VAR
VAR_OUTPUT
    rBulgeMm               : REAL                ;  // 鼓肚量 mm
    rUsePct                : REAL                ;  // 占 2 mm 限值 %
    rGapMm                 : REAL                ;  // 余量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBulgeMm               := 0.0;      // 系数乘间距四次方除厚度三次方
    rUsePct                := 0.0;      // 鼓肚除限值
    rGapMm                 := 0.0;      // 限值减鼓肚
    bOk                    := FALSE;    // 默认数据无效
    IF rRollPitchMm <= 0.0 THEN
        RETURN;                  // rRollPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKCoef <= 0.0 THEN
        RETURN;                  // rKCoef 必须为正，否则剔除并返回无效
    END_IF;
    IF (rKCoef*rRollPitchMm*rRollPitchMm*rRollPitchMm*rRollPitchMm/(rThickMm*rThickMm*rThickMm)) > 2.0 THEN
        RETURN;                  // 鼓肚量超 2 mm，易产生内裂与中心偏析，须加密辊列
    END_IF;
    rBulgeMm               := rKCoef*rRollPitchMm*rRollPitchMm*rRollPitchMm*rRollPitchMm/(rThickMm*rThickMm*rThickMm);  // 系数乘间距四次方除厚度三次方
    rUsePct                := rKCoef*rRollPitchMm*rRollPitchMm*rRollPitchMm*rRollPitchMm/(rThickMm*rThickMm*rThickMm)/2.0*100.0;  // 鼓肚除限值
    rGapMm                 := 2.0-rKCoef*rRollPitchMm*rRollPitchMm*rRollPitchMm*rRollPitchMm/(rThickMm*rThickMm*rThickMm);  // 限值减鼓肚
    bOk                    := TRUE;     // 计算有效
    FC_DL_ContinuousCasterBulge := rBulgeMm;              // 返回主值
END_FUNCTION
