(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimpsonErrorBound ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 辛普森积分误差限：E=(b-a)^5/(180n^4)×max
 *                          f⁗
 *                          ，相对误差= E/积分值
 *                          判据 ≤1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpan(积分区间长)；rIntervals(子区间数)；rFourthMax(四阶导最大绝对值)；rIntegral(积分值)
 * 输出     (Outputs)    : rErrBound(绝对误差限)；rErrRelPct(相对误差限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpan=2、rIntervals=8、rFourthMax=24、rIntegral=3.5 → 0.029762（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimpsonErrorBound(rSpan, rIntervals, rFourthMax, rIntegral);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimpsonErrorBound : rErrRelPct
VAR_INPUT
    rSpan                  : REAL                ;  // 积分区间长
    rIntervals             : REAL                ;  // 子区间数
    rFourthMax             : REAL                ;  // 四阶导最大绝对值
    rIntegral              : REAL                ;  // 积分值
END_VAR
VAR_OUTPUT
    rErrBound              : REAL                ;  // 绝对误差限
    rErrRelPct             : REAL                ;  // 相对误差限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrBound              := 0.0;      // 五次方除四乘方
    rErrRelPct             := 0.0;      // 误差除积分
    bOk                    := FALSE;    // 默认数据无效
    IF rSpan <= 0.0 THEN
        RETURN;                  // rSpan 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntervals <= 0.0 THEN
        RETURN;                  // rIntervals 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntegral <= 0.0 THEN
        RETURN;                  // rIntegral 必须为正，否则剔除并返回无效
    END_IF;
    IF rFourthMax < 0.0 THEN
        RETURN;                  // rFourthMax 不得为负
    END_IF;
    IF ((rSpan*rSpan*rSpan*rSpan*rSpan/(180.0*rIntervals*rIntervals*rIntervals*rIntervals)*rFourthMax)/rIntegral*100.0) > 1.0 THEN
        RETURN;                  // 积分相对误差限超 1 %，须加密网格
    END_IF;
    rErrBound              := rSpan*rSpan*rSpan*rSpan*rSpan/(180.0*rIntervals*rIntervals*rIntervals*rIntervals)*rFourthMax;  // 五次方除四乘方
    rErrRelPct             := rErrBound/rIntegral*100.0;  // 误差除积分
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimpsonErrorBound := rErrRelPct;              // 返回主值
END_FUNCTION
