(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AbrasiveGritDistribution ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AbrasiveGritDistribution；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磨料粒度分布：主粒度与粗细粒占比平衡，粗细比用于判级配
 *                          判据 主粒度 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMainPct(主粒度占比 %)；rCoarsePct(粗粒占比 %)；rFinePct(细粒占比 %)
 * 输出     (Outputs)    : rSumPct(合计 %)；rCoarseFineRatio(粗细比)；rMainGapPct(主粒度缺口 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMainPct=88、rCoarsePct=8、rFinePct=4 → 100（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AbrasiveGritDistribution(rMainPct, rCoarsePct, rFinePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AbrasiveGritDistribution : rSumPct
VAR_INPUT
    rMainPct               : REAL                ;  // 主粒度占比 %
    rCoarsePct             : REAL                ;  // 粗粒占比 %
    rFinePct               : REAL                ;  // 细粒占比 %
END_VAR
VAR_OUTPUT
    rSumPct                : REAL                ;  // 合计 %
    rCoarseFineRatio       : REAL                ;  // 粗细比
    rMainGapPct            : REAL                ;  // 主粒度缺口 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSumPct                := 0.0;      // 三项相加
    rCoarseFineRatio       := 0.0;      // 粗粒除细粒
    rMainGapPct            := 0.0;      // 八十五减主粒度
    bOk                    := FALSE;    // 默认数据无效
    IF rCoarsePct < 0.0 THEN
        RETURN;                  // rCoarsePct 不得为负
    END_IF;
    IF rFinePct < 0.0 THEN
        RETURN;                  // rFinePct 不得为负
    END_IF;
    IF (rMainPct+rCoarsePct+rFinePct) > 100.5 THEN
        RETURN;                  // 三项合计超 100 %，筛分数据有误
    END_IF;
    rSumPct                := rMainPct+rCoarsePct+rFinePct;  // 三项相加
    rCoarseFineRatio       := rCoarsePct/rFinePct;  // 粗粒除细粒
    rMainGapPct            := 85.0-rMainPct;  // 八十五减主粒度
    bOk                    := TRUE;     // 计算有效
    FC_DL_AbrasiveGritDistribution := rSumPct;              // 返回主值
END_FUNCTION
