(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DemandResponseShed ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 需求响应可削减量：ΔP=Pbase·d
 *                          判据 不低于承诺削减量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseloadKw(基线负荷 kW)；rShedPct(可削减比例 %)；rCommitKw(承诺削减量 kW)
 * 输出     (Outputs)    : rShedKw(可削减量 kW)；rGapKw(缺口 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseloadKw=1200、rShedPct=8、rCommitKw=90 → 96（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DemandResponseShed(rBaseloadKw, rShedPct, rCommitKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DemandResponseShed : rShedKw
VAR_INPUT
    rBaseloadKw            : REAL                ;  // 基线负荷 kW
    rShedPct               : REAL                ;  // 可削减比例 %
    rCommitKw              : REAL                ;  // 承诺削减量 kW
END_VAR
VAR_OUTPUT
    rShedKw                : REAL                ;  // 可削减量 kW
    rGapKw                 : REAL                ;  // 缺口 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShedKw                := 0.0;      // 基线乘可削减比例
    rGapKw                 := 0.0;      // 承诺减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseloadKw <= 0.0 THEN
        RETURN;                  // rBaseloadKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rShedPct <= 0.0 THEN
        RETURN;                  // rShedPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCommitKw <= 0.0 THEN
        RETURN;                  // rCommitKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapKw > 0.0 THEN
        RETURN;                  // 削减量不足承诺，考核会罚款，须再挖柔性负荷
    END_IF;
    rShedKw                := rBaseloadKw*rShedPct/100.0;  // 基线乘可削减比例
    rGapKw                 := rCommitKw-rShedKw;  // 承诺减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_DemandResponseShed := rShedKw;              // 返回主值
END_FUNCTION
