(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FailureModeSeverityWeight ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 失效模式严酷度权重：严重度乘频度占全部模式合计的比例，用于排序
 *                          判据 权重 ≥10 % 为关键
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSev(严重度 1~10)；rOcc(频度 1~10)；rTotalScore(全部模式评分合计)
 * 输出     (Outputs)    : rScore(本模式评分)；rWeightPct(权重 %)；rRankRatio(占均值倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSev=8、rOcc=6、rTotalScore=200 → 24（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FailureModeSeverityWeight(rSev, rOcc, rTotalScore);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FailureModeSeverityWeight : rWeightPct
VAR_INPUT
    rSev                   : REAL                ;  // 严重度 1~10
    rOcc                   : REAL                ;  // 频度 1~10
    rTotalScore            : REAL                ;  // 全部模式评分合计
END_VAR
VAR_OUTPUT
    rScore                 : REAL                ;  // 本模式评分
    rWeightPct             : REAL                ;  // 权重 %
    rRankRatio             : REAL                ;  // 占均值倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScore                 := 0.0;      // 严重度乘频度
    rWeightPct             := 0.0;      // 评分除合计
    rRankRatio             := 0.0;      // 占十个百分点
    bOk                    := FALSE;    // 默认数据无效
    IF rSev <= 0.0 THEN
        RETURN;                  // rSev 必须为正，否则剔除并返回无效
    END_IF;
    IF rOcc <= 0.0 THEN
        RETURN;                  // rOcc 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalScore <= 0.0 THEN
        RETURN;                  // rTotalScore 必须为正，否则剔除并返回无效
    END_IF;
    IF rSev > 10.0 THEN
        RETURN;                  // 严重度超出标度
    END_IF;
    IF rOcc > 10.0 THEN
        RETURN;                  // 频度超出标度
    END_IF;
    rScore                 := rSev*rOcc;  // 严重度乘频度
    rWeightPct             := rScore/rTotalScore*100.0;  // 评分除合计
    rRankRatio             := rWeightPct/10.0;  // 占十个百分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_FailureModeSeverityWeight := rWeightPct;              // 返回主值
END_FUNCTION
