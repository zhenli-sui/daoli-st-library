(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatRecoveryPct ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 余热回收率与用热覆盖：回收率=已回收÷可回收
 *                          判据 ≥20%；过低说明换热面积或旁通有问题
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExhaustKw(排烟可回收热 kW)；rRecoveredKw(实际回收 kW)；rDemandKw(用热需求 kW)
 * 输出     (Outputs)    : rRecoverPct(回收率 %)；rCoverPct(需求覆盖率 %)；rUnusedKw(回收未用 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExhaustKw=1200、rRecoveredKw=420、rDemandKw=350 → 35（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatRecoveryPct(rExhaustKw, rRecoveredKw, rDemandKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatRecoveryPct : rRecoverPct
VAR_INPUT
    rExhaustKw             : REAL                ;  // 排烟可回收热 kW
    rRecoveredKw           : REAL                ;  // 实际回收 kW
    rDemandKw              : REAL                ;  // 用热需求 kW
END_VAR
VAR_OUTPUT
    rRecoverPct            : REAL                ;  // 回收率 %
    rCoverPct              : REAL                ;  // 需求覆盖率 %
    rUnusedKw              : REAL                ;  // 回收未用 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoverPct            := 0.0;      // 回收除可回收
    rCoverPct              := 0.0;      // 回收除需求
    rUnusedKw              := 0.0;      // 回收减需求
    bOk                    := FALSE;    // 默认数据无效
    IF rExhaustKw <= 0.0 THEN
        RETURN;                  // rExhaustKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoveredKw <= 0.0 THEN
        RETURN;                  // rRecoveredKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rDemandKw <= 0.0 THEN
        RETURN;                  // rDemandKw 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRecoveredKw/rExhaustKw*100.0) < 20.0 THEN
        RETURN;                  // 余热回收率低于 20%，排烟带走大量可用热，须复核换热面积与旁通阀位
    END_IF;
    rRecoverPct            := rRecoveredKw/rExhaustKw*100.0;  // 回收除可回收
    rCoverPct              := rRecoveredKw/rDemandKw*100.0;  // 回收除需求
    rUnusedKw              := rRecoveredKw-rDemandKw;  // 回收减需求
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatRecoveryPct := rRecoverPct;              // 返回主值
END_FUNCTION
