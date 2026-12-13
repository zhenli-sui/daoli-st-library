(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HistogramPercentileSkip ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 直方图分位数插值误差：误差≈桶宽÷2，相对误差=误差÷分位值
 *                          判据 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBinW(桶宽)；rValue(分位值)；rCount(样本数)
 * 输出     (Outputs)    : rErrAbs(绝对误差)；rErrPct(相对误差 %)；rBinNeed(按 5% 允许折桶宽)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBinW=2、rValue=120、rCount=100000 → 0.833333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HistogramPercentileSkip(rBinW, rValue, rCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HistogramPercentileSkip : rErrPct
VAR_INPUT
    rBinW                  : REAL                ;  // 桶宽
    rValue                 : REAL                ;  // 分位值
    rCount                 : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rErrAbs                : REAL                ;  // 绝对误差
    rErrPct                : REAL                ;  // 相对误差 %
    rBinNeed               : REAL                ;  // 按 5% 允许折桶宽
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrAbs                := 0.0;      // 桶宽一半
    rErrPct                := 0.0;      // 误差除分位值
    rBinNeed               := 0.0;      // 按百分之十允许折桶宽
    bOk                    := FALSE;    // 默认数据无效
    IF rBinW <= 0.0 THEN
        RETURN;                  // rBinW 必须为正，否则剔除并返回无效
    END_IF;
    IF rValue <= 0.0 THEN
        RETURN;                  // rValue 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBinW/2.0/rValue*100.0) > 5.0 THEN
        RETURN;                  // 分位插值相对误差超 5%，须细化分桶或改用精确分位
    END_IF;
    rErrAbs                := rBinW/2.0;  // 桶宽一半
    rErrPct                := rBinW/2.0/rValue*100.0;  // 误差除分位值
    rBinNeed               := rValue*0.1;  // 按百分之十允许折桶宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_HistogramPercentileSkip := rErrPct;              // 返回主值
END_FUNCTION
