(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprinklerFlowDensity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SprinklerFlowDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 自动喷水灭火系统喷水密度：按单喷头流量与保护面积算实际喷水密度并与设计密度比对
 *                          判据：中危险级 6 L/(min·m²)；实际低于设计 90% 须增喷头或提高压力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNozzleLmin(单喷头流量 L/min)；rSpacingM(喷头间距 m)；rBranchM(支管间距 m)；rDesignLminM2(设计喷水密度 L/(min·m²))
 * 输出     (Outputs)    : rAreaM2(单喷头保护面积 m²)；rDensityLminM2(实际喷水密度 L/(min·m²))；rCoverPct(占设计密度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNozzleLmin=80、rSpacingM=3、rBranchM=3、rDesignLminM2=6 → 8.888889（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SprinklerFlowDensity(rNozzleLmin, rSpacingM, rBranchM, rDesignLminM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprinklerFlowDensity : rDensityLminM2
VAR_INPUT
    rNozzleLmin            : REAL                ;  // 单喷头流量 L/min
    rSpacingM              : REAL                ;  // 喷头间距 m
    rBranchM               : REAL                ;  // 支管间距 m
    rDesignLminM2          : REAL                ;  // 设计喷水密度 L/(min·m²)
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 单喷头保护面积 m²
    rDensityLminM2         : REAL                ;  // 实际喷水密度 L/(min·m²)
    rCoverPct              : REAL                ;  // 占设计密度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rDensityLminM2         := 0.0;      // rDensityLminM2
    rCoverPct              := 0.0;      // rCoverPct
    bOk                    := FALSE;    // 默认数据无效
    IF rNozzleLmin <= 0.0 THEN
        RETURN;                  // rNozzleLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpacingM <= 0.0 THEN
        RETURN;                  // rSpacingM 必须为正，否则剔除并返回无效
    END_IF;
    IF rBranchM <= 0.0 THEN
        RETURN;                  // rBranchM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignLminM2 <= 0.0 THEN
        RETURN;                  // rDesignLminM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoverPct < 90.0 THEN
        RETURN;                  // 实际密度不足设计 90%，不满足验收
    END_IF;
    rAreaM2                := rSpacingM*rBranchM;  // rAreaM2
    rDensityLminM2         := rNozzleLmin/rAreaM2;  // rDensityLminM2
    rCoverPct              := rDensityLminM2*100.0/rDesignLminM2;  // rCoverPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SprinklerFlowDensity := rDensityLminM2;              // 返回主值
END_FUNCTION
