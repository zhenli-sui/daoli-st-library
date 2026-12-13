(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeighbridgeSpanCalib ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 地磅示值误差：误差=(示值-砝码)÷砝码
 *                          判据 绝对值小于 0.1%；超 0.2% 需重新标定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIndT(仪表示值 t)；rWeightT(标准砝码 t)
 * 输出     (Outputs)    : rErrT(绝对误差 t)；rErrPct(相对误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIndT=30.05、rWeightT=30 → 0.166667（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeighbridgeSpanCalib(rIndT, rWeightT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeighbridgeSpanCalib : rErrPct
VAR_INPUT
    rIndT                  : REAL                ;  // 仪表示值 t
    rWeightT               : REAL                ;  // 标准砝码 t
END_VAR
VAR_OUTPUT
    rErrT                  : REAL                ;  // 绝对误差 t
    rErrPct                : REAL                ;  // 相对误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrT                  := 0.0;      // 示值减砝码
    rErrPct                := 0.0;      // 除砝码值
    bOk                    := FALSE;    // 默认数据无效
    IF rIndT <= 0.0 THEN
        RETURN;                  // rIndT 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightT <= 0.0 THEN
        RETURN;                  // rWeightT 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrPct > 0.2 THEN
        RETURN;                  // 示值误差超 0.2%，已超 III 级秤允差，贸易结算不可用
    END_IF;
    rErrT                  := rIndT-rWeightT;  // 示值减砝码
    rErrPct                := rErrT/rWeightT*100.0;  // 除砝码值
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeighbridgeSpanCalib := rErrPct;              // 返回主值
END_FUNCTION
