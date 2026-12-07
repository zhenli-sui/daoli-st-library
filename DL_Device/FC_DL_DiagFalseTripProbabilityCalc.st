(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFalseTripProbabilityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（误跳闸率与表决结构）
 * 功能 (Function)       :
 *   安全回路「误跳闸率」（STR）随表决结构变化的估算：1oo1 / 1oo2 / 2oo3。
 *   这条曲线是选型时最常被忽略的一半：把 1oo1 改成 1oo2 是把危险失效概率降下来，
 *   代价是误跳闸率翻倍（任一通道动就跳）；再改成 2oo3 才把误跳闸拉回去，
 *   但要多一路仪表和一套表决。决策必须带着这两个数一起做，只看 PFD 会选错。
 *   本件只算误跳闸侧，危险侧 PFD 由另一件负责，两者不可互相替代。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-6 附录 B（表决组
 *                         失效概率与共因 β 因子模型）、ISA-TR84.00.02（SIF 误动作率
 *                         spurious trip rate 的计算与选型权衡）；公式按简化工程式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 失效率单位「每 10^6 小时」；nVote = 1 → 1oo1、2 → 1oo2、3 → 2oo3，
 *                         其他值按无效处理（返回 0 并置 bValid=FALSE）；
 *                         2oo3 的表达式用到检验间隔 Ti（小时），单位必须与失效率一致
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（λs = 安全侧失效率 [1/h]，β = 共因比例，Ti = 检验间隔 [h]）:
//   1oo1：STR = λs
//   1oo2：STR = 2·λs·(1-β) + β·λs
//   2oo3：STR = 3·λs²·Ti + β·λs        （两路同时失效才跳，需落在同一检验间隔内）
//   MTBF_sp = 1 / STR
// 调用示例 / usage:
//   rStr := FC_DL_DiagFalseTripProbabilityCalc(rLambdaSafePer1e6h := 6.0, rBeta := 0.05,
//             rTiH := 8760.0, nVote := 2, rStrPer1e6h => rS, rMtbfSpuriousH => rM,
//             bAcceptable => bOk, bValid => bV);
// 扫描周期 / 按需（SIF 设计阶段与改造评审时计算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；须与 SIL 验证工具同参比对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFalseTripProbabilityCalc : REAL
VAR_INPUT
    rLambdaSafePer1e6h : REAL;  // 安全侧（误动）失效率 [每 10^6 h]
    rBeta              : REAL;  // 共因比例 β（0~0.1）
    rTiH               : REAL;  // 检验间隔 [h]
    nVote              : INT;   // 1 / 2 / 3 对应 1oo1 / 1oo2 / 2oo3
END_VAR
VAR_OUTPUT
    rStrPer1e6h    : REAL;  // 误跳闸率 [每 10^6 h]
    rMtbfSpuriousH : REAL;  // 误跳闸前平均时间 [h]
    bAcceptable    : BOOL;  // TRUE = MTBF_sp >= 87600 h（约 10 年，工程惯例）
    bValid         : BOOL;  // TRUE = 表决结构合法
END_VAR
VAR CONSTANT
    DL_M     : REAL := 1000000.0;
    DL_TGT   : REAL := 87600.0;    // 10 年
    DL_EPS   : REAL := 1.0E-12;
    DL_BMAX  : REAL := 0.5;
END_VAR
VAR
    rLs    : REAL;
    rB     : REAL;
    rStr   : REAL;
END_VAR

// 段 1｜预置
rStrPer1e6h := 0.0;
rMtbfSpuriousH := 0.0;
bAcceptable := FALSE;
bValid := FALSE;

IF (rLambdaSafePer1e6h > DL_EPS) AND (rTiH > 0.0) AND (nVote >= 1) AND (nVote <= 3) THEN
    bValid := TRUE;
    rLs := rLambdaSafePer1e6h / DL_M;      // 换算到 1/h
    rB := LIMIT(0.0, rBeta, DL_BMAX);

    CASE nVote OF
    1:
        rStr := rLs;
    2:
        rStr := 2.0 * rLs * (1.0 - rB) + rB * rLs;
    3:
        rStr := 3.0 * rLs * rLs * rTiH + rB * rLs;
    ELSE
        rStr := 0.0;
    END_CASE;

    IF rStr > DL_EPS THEN
        rStrPer1e6h := rStr * DL_M;
        rMtbfSpuriousH := 1.0 / rStr;
        bAcceptable := rMtbfSpuriousH >= DL_TGT;
    END_IF;
END_IF;

FC_DL_DiagFalseTripProbabilityCalc := rStrPer1e6h;
END_FUNCTION
