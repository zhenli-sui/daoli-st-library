(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagChannelAsymmetryScore
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（通道不对称与共因分离）
 * 功能 (Function)       :
 *   双通道冗余信号的不对称度评分，并且**把「单通道故障」和「共因偏移」分开**。
 *   两路差得大，工程上有两种完全不同的原因：
 *     · 只有一路偏离参考值 → 那一路的传感器/接线坏了，换表即可；
 *     · 两路同向偏离参考值 → 表都没坏，是过程真的变了，或者共用电源/共用取压管出了问题，
 *       这时候去换表是白费工夫，必须查共因。
 *   分开这两件事，是诊断从「报警」走向「可执行结论」的关键一步。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-6 附录 B（1oo2 结构中的
 *                         共因失效 β 因子与共因判定）、IEC 61511-1 第 11.2 节（冗余传感器
 *                         的偏差监测与旁路）、NAMUR NE 43（测量值有效性）；判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 三路输入同一工程量、同一量纲；rSigma 为单通道噪声标准差
 *                         （可由通道抖动统计得到），rK 为判异常的倍数（典型 3~4）；
 *                         参考值 rRef 必须来自**独立**来源（模型、第三通道或工艺推算），
 *                         用 A、B 自己算参考值会把这个判据变成死循环
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   dAB   = A - B            通道间偏差
//   dAR   = A - Ref，dBR = B - Ref
//   判据：|dAB| <= K*sigma → 正常（0）
//         |dAB| >  K*sigma 且 |dAR|>K*sigma 与 |dBR|>K*sigma 同号 → 共因嫌疑（3）
//         |dAB| >  K*sigma 且仅一路偏离参考 → 单通道故障嫌疑（2）
//         其余（两路都偏但方向相反/幅度接近） → 一般漂移（1）
//   score = min(100, |dAB| / (K*sigma) * 50)   仅作强度指示
// 调用示例 / usage:
//   nV := FC_DL_DiagChannelAsymmetryScore(rChA := 12.42, rChB := 12.35, rRef := 12.40,
//           rSigma := 0.05, rK := 3.0, rDeltaAB => rD, rScore => rS, nVerdict => nV,
//           bCommonCause => bCC);
// 扫描周期 / 200 ms（通道偏差是缓变量，不需要更快）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagChannelAsymmetryScore : INT
VAR_INPUT
    rChA   : REAL;   // 通道 A 值
    rChB   : REAL;   // 通道 B 值
    rRef   : REAL;   // 独立参考值
    rSigma : REAL;   // 单通道噪声标准差
    rK     : REAL;   // 异常倍数（典型 3）
END_VAR
VAR_OUTPUT
    rDeltaAB     : REAL;  // 通道间偏差
    rScore       : REAL;  // 不对称强度 0~100
    nVerdict     : INT;   // 0 正常 ｜ 1 漂移 ｜ 2 单通道故障嫌疑 ｜ 3 共因嫌疑
    bCommonCause : BOOL;  // TRUE = 两路同向偏离参考（查共因，不换表）
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_50  : REAL := 50.0;
    DL_EPS : REAL := 0.000001;
END_VAR
VAR
    rTh   : REAL;   // 判定门限
    rAR   : REAL;
    rBR   : REAL;
    bAOut : BOOL;
    bBOut : BOOL;
END_VAR

// 段 1｜预置
rDeltaAB := 0.0;
rScore := 0.0;
nVerdict := 0;
bCommonCause := FALSE;

IF (rSigma > DL_EPS) AND (rK > 0.0) THEN
    rTh := rK * rSigma;
    rDeltaAB := rChA - rChB;
    rAR := rChA - rRef;
    rBR := rChB - rRef;

    // 段 2｜强度指示（与判据解耦，便于趋势观察）
    rScore := ABS(rDeltaAB) / rTh * DL_50;
    IF rScore > DL_100 THEN
        rScore := DL_100;
    END_IF;

    // 段 3｜分类
    IF ABS(rDeltaAB) <= rTh THEN
        nVerdict := 0;
    ELSE
        bAOut := ABS(rAR) > rTh;
        bBOut := ABS(rBR) > rTh;
        IF bAOut AND bBOut AND ((rAR > 0.0) = (rBR > 0.0)) THEN
            // 两路同向偏离：表未必坏，查共用电源/取压管/工艺
            nVerdict := 3;
            bCommonCause := TRUE;
        ELSIF bAOut AND (NOT bBOut) THEN
            nVerdict := 2;   // A 通道单点偏
        ELSIF bBOut AND (NOT bAOut) THEN
            nVerdict := 2;   // B 通道单点偏
        ELSE
            nVerdict := 1;
        END_IF;
    END_IF;
END_IF;

FC_DL_DiagChannelAsymmetryScore := nVerdict;
END_FUNCTION
