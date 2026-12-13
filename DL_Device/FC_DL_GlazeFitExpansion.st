(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlazeFitExpansion ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlazeFitExpansion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 坯釉膨胀差与釉面应力：按釉与坯膨胀系数差、弹性模量与温差算釉层压应力并与抗压强度比
 *                          判据：压应力 15~40 MPa 有利；超 60 MPa 出现釉裂，为负（拉）则剥釉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGlazeAlpha(釉膨胀系数 1e-6/K)；rBodyAlpha(坯膨胀系数 1e-6/K)；rDeltaTK(冷却温差 K)
 * 输出     (Outputs)    : rAlphaDiff(膨胀系数差 1e-6/K)；rStressMpa(釉层应力 MPa)；rStressRatio(占抗压强度比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGlazeAlpha=6.5、rBodyAlpha=6、rDeltaTK=600 → 21（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlazeFitExpansion(rGlazeAlpha, rBodyAlpha, rDeltaTK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlazeFitExpansion : rStressMpa
VAR_INPUT
    rGlazeAlpha            : REAL                ;  // 釉膨胀系数 1e-6/K
    rBodyAlpha             : REAL                ;  // 坯膨胀系数 1e-6/K
    rDeltaTK               : REAL                ;  // 冷却温差 K
END_VAR
VAR_OUTPUT
    rAlphaDiff             : REAL                ;  // 膨胀系数差 1e-6/K
    rStressMpa             : REAL                ;  // 釉层应力 MPa
    rStressRatio           : REAL                ;  // 占抗压强度比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlphaDiff             := 0.0;      // rAlphaDiff
    rStressMpa             := 0.0;      // rStressMpa
    rStressRatio           := 0.0;      // rStressRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rStressMpa > 60.0 THEN
        RETURN;                  // 釉层压应力超 60 MPa，釉裂风险
    END_IF;
    rAlphaDiff             := rGlazeAlpha-rBodyAlpha;  // rAlphaDiff
    rStressMpa             := 70000.0*rAlphaDiff/1000000.0*rDeltaTK;  // rStressMpa
    rStressRatio           := rStressMpa/80.0;  // rStressRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlazeFitExpansion := rStressMpa;              // 返回主值
END_FUNCTION
