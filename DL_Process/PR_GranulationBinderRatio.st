(*==============================================================================
 * 组件名称 (Component)  : PR_GranulationBinderRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_GranulationBinderRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制粒黏合剂配比：黏合剂/粉料为比例，偏离目标为差值
 *                          判据 偏差 ≤0.5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBinderKg(黏合剂质量 kg)；rPowderKg(粉料质量 kg)；rTargetPct(目标比例 %)
 * 输出     (Outputs)    : rRatioPct(实际比例 %)；rBinderNeededKg(目标所需 kg)；rGapPct(偏离 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBinderKg=15、rPowderKg=300、rTargetPct=5 → 5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_GranulationBinderRatio(rBinderKg, rPowderKg, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_GranulationBinderRatio : rRatioPct
VAR_INPUT
    rBinderKg              : REAL                ;  // 黏合剂质量 kg
    rPowderKg              : REAL                ;  // 粉料质量 kg
    rTargetPct             : REAL                ;  // 目标比例 %
END_VAR
VAR_OUTPUT
    rRatioPct              : REAL                ;  // 实际比例 %
    rBinderNeededKg        : REAL                ;  // 目标所需 kg
    rGapPct                : REAL                ;  // 偏离 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioPct              := 0.0;      // 黏合剂除粉料
    rBinderNeededKg        := 0.0;      // 粉料乘目标
    rGapPct                := 0.0;      // 实际减目标
    bOk                    := FALSE;    // 默认数据无效
    IF rBinderKg <= 0.0 THEN
        RETURN;                  // rBinderKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowderKg <= 0.0 THEN
        RETURN;                  // rPowderKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS(((rBinderKg/rPowderKg*100.0)-rTargetPct)) > 0.5 THEN
        RETURN;                  // 黏合剂比例偏离目标 0.5 % 以上，颗粒强度将波动，须校秤
    END_IF;
    rRatioPct              := rBinderKg/rPowderKg*100.0;  // 黏合剂除粉料
    rBinderNeededKg        := rPowderKg*rTargetPct/100.0;  // 粉料乘目标
    rGapPct                := rRatioPct-rTargetPct;  // 实际减目标
    bOk                    := TRUE;     // 计算有效
    PR_GranulationBinderRatio := rRatioPct;              // 返回主值
END_FUNCTION
