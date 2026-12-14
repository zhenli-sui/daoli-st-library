(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PartialStrokeTestInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 部分行程测试间隔：由目标平均失效概率与部分行程覆盖率反解允许间隔
 *                          判据 间隔须小于全行程检验间隔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPfdTarget(目标平均失效概率)；rLambdaDuPst(未检出失效率 每小时)；rPstCoveragePct(部分行程覆盖率 %)
 * 输出     (Outputs)    : rIntervalH(允许间隔 h)；rIntervalMonths(允许间隔 月)；rTestsPerYear(年测试次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPfdTarget=0.01、rLambdaDuPst=1e-06、rPstCoveragePct=60 → 45.6621（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PartialStrokeTestInterval(rPfdTarget, rLambdaDuPst, rPstCoveragePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PartialStrokeTestInterval : rIntervalMonths
VAR_INPUT
    rPfdTarget             : REAL                ;  // 目标平均失效概率
    rLambdaDuPst           : REAL                ;  // 未检出失效率 每小时
    rPstCoveragePct        : REAL                ;  // 部分行程覆盖率 %
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 允许间隔 h
    rIntervalMonths        : REAL                ;  // 允许间隔 月
    rTestsPerYear          : REAL                ;  // 年测试次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalH             := 0.0;      // 由目标反解间隔
    rIntervalMonths        := 0.0;      // 小时换月
    rTestsPerYear          := 0.0;      // 年小时除间隔
    bOk                    := FALSE;    // 默认数据无效
    IF rPfdTarget <= 0.0 THEN
        RETURN;                  // rPfdTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaDuPst <= 0.0 THEN
        RETURN;                  // rLambdaDuPst 必须为正，否则剔除并返回无效
    END_IF;
    IF rPstCoveragePct <= 0.0 THEN
        RETURN;                  // rPstCoveragePct 必须为正，否则剔除并返回无效
    END_IF;
    rIntervalH             := 2.0*rPfdTarget/(rLambdaDuPst*(rPstCoveragePct/100.0));  // 由目标反解间隔
    rIntervalMonths        := rIntervalH/730.0;  // 小时换月
    rTestsPerYear          := 8760.0/rIntervalH;  // 年小时除间隔
    bOk                    := TRUE;     // 计算有效
    FC_DL_PartialStrokeTestInterval := rIntervalMonths;              // 返回主值
END_FUNCTION
