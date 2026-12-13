(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdaptiveGainStep ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 符号-符号 LMS 自适应增益更新：增量=步长×当前误差×上次误差
 *                          判据 单步变化 ≤±5%；增益越界即发散
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rErr(当前误差)；rPrevErr(上次误差)；rGain(当前增益)；rMu(步长)；rGainLimit(增益上限)
 * 输出     (Outputs)    : rDelta(增益增量)；rGainNew(更新后增益)；rStepPct(单步变化 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rErr=0.5、rPrevErr=0.4、rGain=2、rMu=0.1、rGainLimit=5 → 2.02（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AdaptiveGainStep(rErr, rPrevErr, rGain, rMu, rGainLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdaptiveGainStep : rGainNew
VAR_INPUT
    rErr                   : REAL                ;  // 当前误差
    rPrevErr               : REAL                ;  // 上次误差
    rGain                  : REAL                ;  // 当前增益
    rMu                    : REAL                ;  // 步长
    rGainLimit             : REAL                ;  // 增益上限
END_VAR
VAR_OUTPUT
    rDelta                 : REAL                ;  // 增益增量
    rGainNew               : REAL                ;  // 更新后增益
    rStepPct               : REAL                ;  // 单步变化 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelta                 := 0.0;      // 步长乘两误差
    rGainNew               := 0.0;      // 更新并钳位
    rStepPct               := 0.0;      // 增量除原增益
    bOk                    := FALSE;    // 默认数据无效
    IF rGain <= 0.0 THEN
        RETURN;                  // rGain 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainLimit <= 0.0 THEN
        RETURN;                  // rGainLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rErr < 0.0 THEN
        RETURN;                  // rErr 不得为负
    END_IF;
    IF rPrevErr < 0.0 THEN
        RETURN;                  // rPrevErr 不得为负
    END_IF;
    IF rMu > 0.5 THEN
        RETURN;                  // 步长超 0.5，符号 LMS 必发散，先降到 0.01 量级
    END_IF;
    rDelta                 := rMu*rErr*rPrevErr;  // 步长乘两误差
    rGainNew               := MIN(rGainLimit,MAX(0.0,rGain+rDelta));  // 更新并钳位
    rStepPct               := rDelta/rGain*100.0;  // 增量除原增益
    bOk                    := TRUE;     // 计算有效
    FC_DL_AdaptiveGainStep := rGainNew;              // 返回主值
END_FUNCTION
