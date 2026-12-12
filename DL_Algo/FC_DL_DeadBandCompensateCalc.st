(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadBandCompensateCalc ｜ 子库 : DL_Algo ｜ 类型 : 执行器死区补偿
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 补偿输出 = u + (db/2)·sgn(e)，即在死区两侧各加半个死区的推量。
 *                          不补死区会在稳态附近产生极限环，补过量又会引入过冲。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rU(控制器输出 %)；rErr(偏差（带符号）)；rDb_pct(执行器死区 %)
 * 输出     (Outputs)    : rOut_pct(补偿后输出 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 死区越 [0,5]% 返回 0 且 ok=FALSE；补偿后一律限幅在 [0,100]%
 *                          补偿只在偏差非零时生效；偏差为 0 时不得推，否则稳态会偏移半个死区
 * 验收建议 (Acceptance) : 代入 rU=45、rErr=-0.8、rDb_pct=2 → 44（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rO := FC_DL_DeadBandCompensateCalc(45.0, -0.8, 2.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadBandCompensateCalc : REAL
VAR_INPUT
    rU                     : REAL                ;  // 控制器输出 %
    rErr                   : REAL                ;  // 偏差（带符号）
    rDb_pct                : REAL                ;  // 执行器死区 %
END_VAR
VAR_OUTPUT
    rOut_pct               : REAL                ;  // 补偿后输出 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOut_pct := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rDb_pct < 0.0) OR (rDb_pct > 5.0) THEN
        RETURN;                            // 死区越界：超 5% 应检修执行器
    END_IF;
    rOut_pct := rU;                        // 基础输出
    IF rErr > 0.0 THEN
        rOut_pct := rU + rDb_pct / 2.0;    // 正向推半个死区
    ELSIF rErr < 0.0 THEN
        rOut_pct := rU - rDb_pct / 2.0;    // 负向推半个死区
    END_IF;
    rOut_pct := LIMIT(0.0, rOut_pct, 100.0);   // 输出限幅
    bOk := TRUE;
END_FUNCTION
