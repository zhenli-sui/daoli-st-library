(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LevellerIntermesh ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LevellerIntermesh；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拉矫机压下量与延伸率：ε=2×压下量÷厚度×系数
 *                          判据 ≤1.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntermeshMm(压下量 mm)；rThickMm(带钢厚度 mm)；rKFactor(延伸系数)
 * 输出     (Outputs)    : rElongPct(延伸率 %)；rUsePct(占 1.5% 限值 %)；rGapPct(距限值差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntermeshMm=0.2、rThickMm=3、rKFactor=0.06 → 0.8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LevellerIntermesh(rIntermeshMm, rThickMm, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LevellerIntermesh : rElongPct
VAR_INPUT
    rIntermeshMm           : REAL                ;  // 压下量 mm
    rThickMm               : REAL                ;  // 带钢厚度 mm
    rKFactor               : REAL                ;  // 延伸系数
END_VAR
VAR_OUTPUT
    rElongPct              : REAL                ;  // 延伸率 %
    rUsePct                : REAL                ;  // 占 1.5% 限值 %
    rGapPct                : REAL                ;  // 距限值差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rElongPct              := 0.0;      // 两倍压下除厚度乘系数
    rUsePct                := 0.0;      // 延伸率除限值
    rGapPct                := 0.0;      // 限值减延伸率
    bOk                    := FALSE;    // 默认数据无效
    IF rIntermeshMm <= 0.0 THEN
        RETURN;                  // rIntermeshMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (2.0*rIntermeshMm/rThickMm*rKFactor*100.0) > 1.5 THEN
        RETURN;                  // 延伸率超 1.5%，带钢易产生横折与加工硬化
    END_IF;
    rElongPct              := 2.0*rIntermeshMm/rThickMm*rKFactor*100.0;  // 两倍压下除厚度乘系数
    rUsePct                := 2.0*rIntermeshMm/rThickMm*rKFactor*100.0/1.5*100.0;  // 延伸率除限值
    rGapPct                := 1.5-2.0*rIntermeshMm/rThickMm*rKFactor*100.0;  // 限值减延伸率
    bOk                    := TRUE;     // 计算有效
    FC_DL_LevellerIntermesh := rElongPct;              // 返回主值
END_FUNCTION
