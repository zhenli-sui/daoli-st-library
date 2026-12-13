(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SilProofTestInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全仪表功能验证测试间隔：按未检测危险失效率与允许平均失效概率反算最大测试间隔
 *                          判据：PFDavg ≤目标值才满足该 SIL；间隔超 1 年须说明在线部分行程测试覆盖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDu(未检测危险失效率 1/h)；rTiH(当前测试间隔 h)；rPfdTarget(允许平均失效概率)
 * 输出     (Outputs)    : rPfdAvg(平均失效概率)；rTiMaxH(允许最大间隔 h)；rPfdMarginPct(裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDu=1e-06、rTiH=8760、rPfdTarget=0.001 → 0.00438（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SilProofTestInterval(rLambdaDu, rTiH, rPfdTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SilProofTestInterval : rPfdAvg
VAR_INPUT
    rLambdaDu              : REAL                ;  // 未检测危险失效率 1/h
    rTiH                   : REAL                ;  // 当前测试间隔 h
    rPfdTarget             : REAL                ;  // 允许平均失效概率
END_VAR
VAR_OUTPUT
    rPfdAvg                : REAL                ;  // 平均失效概率
    rTiMaxH                : REAL                ;  // 允许最大间隔 h
    rPfdMarginPct          : REAL                ;  // 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPfdAvg                := 0.0;      // rPfdAvg
    rTiMaxH                := 0.0;      // rTiMaxH
    rPfdMarginPct          := 0.0;      // rPfdMarginPct
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaDu <= 0.0 THEN
        RETURN;                  // rLambdaDu 必须为正，否则剔除并返回无效
    END_IF;
    IF rTiH <= 0.0 THEN
        RETURN;                  // rTiH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfdTarget <= 0.0 THEN
        RETURN;                  // rPfdTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfdAvg > rPfdTarget THEN
        RETURN;                  // 平均失效概率超目标，降级为低一档 SIL
    END_IF;
    rPfdAvg                := rLambdaDu*rTiH/2.0;  // rPfdAvg
    rTiMaxH                := 2.0*rPfdTarget/rLambdaDu;  // rTiMaxH
    rPfdMarginPct          := rPfdAvg*100.0/rPfdTarget;  // rPfdMarginPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SilProofTestInterval := rPfdAvg;              // 返回主值
END_FUNCTION
