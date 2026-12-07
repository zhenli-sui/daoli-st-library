(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FaultTreeProbEval
 * 类型 (Type)           : FB（故障树 AND/OR 门概率求值）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 两输入故障树（fault tree）概率的自底向上求值。给定底事件
 *                         发生概率与各中间门的类型（与门/或门），算出顶事件概率。
 *                         现场价值在于「用同一套数据回答哪个改造值得做」：把某个底事件
 *                         概率从 1e-3 降到 1e-4，顶事件能降多少，一眼可见。
 *                         与「诊断树逐层判定」是两件事：那是找已发生的根因，这是算未发生的概率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61025 (Fault Tree Analysis)
 *                         关于 AND/OR 门布尔与概率运算规则、IEC 60812 (FMEA) 关于
 *                         底事件概率取值惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         8 节点定长，无递归调用（PLC 不支持递归）。
 * 接口约定 (Contract)   : 8 个节点按下标升序求值，故子节点下标必须小于父节点下标
 *                         （拓扑序），违反置 bBad 并把该门按 0 处理。anGate 0=底事件 /
 *                         1=与门 / 2=或门。概率裁剪到 0..1 防止数值越界。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] arLeafProb  : ARRAY[0..7] OF REAL ｜ 底事件概率（anGate=0 时使用）
// [IN   ] anGate      : ARRAY[0..7] OF INT ｜ 0 底事件 / 1 与门 / 2 或门
// [IN   ] anChildA    : ARRAY[0..7] OF INT ｜ 左子节点下标
// [IN   ] anChildB    : ARRAY[0..7] OF INT ｜ 右子节点下标
// [IN   ] bModeMinCut : BOOL ｜ TRUE 走一阶近似（求和/求积），FALSE 走精确式
// [OUT  ] arNodeProb  : ARRAY[0..7] OF REAL ｜ 各节点求值结果
// [OUT  ] rTopProb    : REAL ｜ 顶事件（节点 7）概率
// [OUT  ] bBad        : BOOL ｜ 拓扑序错误或参数越界
// [OUT  ] nEvalCnt    : INT ｜ 参与求值的门数
// 计算口径 / formula: 与门 P = Pa·Pb；或门 P = 1-(1-Pa)(1-Pb)
// 调用示例 / usage: fbFt(bEn := TRUE, arLeafProb := arP, anGate := anG,
//   anChildA := anCA, anChildB := anCB);
//   IF NOT fbFt.bBad THEN 用 fbFt.rTopProb 做改造前后对比 END_IF
// 扫描周期 / scan:   每周期调用一次即可；输入不变时结果稳定，可放在慢任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FaultTreeProbEval
VAR_INPUT
    bEn        : BOOL;
    arLeafProb : ARRAY[0..7] OF REAL;
    anGate     : ARRAY[0..7] OF INT;
    anChildA   : ARRAY[0..7] OF INT;
    anChildB   : ARRAY[0..7] OF INT;
    bModeMinCut: BOOL;
END_VAR
VAR_OUTPUT
    arNodeProb : ARRAY[0..7] OF REAL;
    rTopProb   : REAL;
    bBad       : BOOL;
    nEvalCnt   : INT;
END_VAR
VAR
    i     : INT;
    j1    : INT;
    j2    : INT;
    rA    : REAL;
    rB    : REAL;
    rV    : REAL;
    nG    : INT;
END_VAR

bBad := FALSE;
nEvalCnt := 0;
rTopProb := 0.0;

IF NOT bEn THEN
    RETURN;
END_IF;

FOR i := 0 TO 7 DO
    arNodeProb[i] := 0.0;
END_FOR;

(* 一阶近似：与门取最小概率，或门取最大概率（现场快速估算常用） *)
FOR i := 0 TO 7 DO
    nG := anGate[i];

    IF nG = 0 THEN
        rV := arLeafProb[i];
        IF rV < 0.0 THEN
            rV := 0.0;
            bBad := TRUE;
        END_IF;
        IF rV > 1.0 THEN
            rV := 1.0;
            bBad := TRUE;
        END_IF;
        arNodeProb[i] := rV;
    ELSE
        j1 := anChildA[i];
        j2 := anChildB[i];
        IF (j1 < 0) OR (j1 >= i) OR (j2 < 0) OR (j2 >= i) THEN
            bBad := TRUE;                      (* 违反拓扑序：子节点必须在父节点之前 *)
            arNodeProb[i] := 0.0;
        ELSE
            rA := arNodeProb[j1];
            rB := arNodeProb[j2];
            IF (nG <> 1) AND (nG <> 2) THEN
                bBad := TRUE;
                rV := 0.0;
            ELSIF nG = 1 THEN
                IF bModeMinCut THEN
                    rV := MIN(rA, rB);         (* 与门：两者同时发生，取小 *)
                ELSE
                    rV := rA * rB;             (* 精确式：独立性假设下相乘 *)
                END_IF;
            ELSE
                IF bModeMinCut THEN
                    rV := MAX(rA, rB);         (* 或门：任一发生，取大 *)
                ELSE
                    rV := 1.0 - ((1.0 - rA) * (1.0 - rB));
                END_IF;
            END_IF;
            IF rV < 0.0 THEN
                rV := 0.0;
            END_IF;
            IF rV > 1.0 THEN
                rV := 1.0;
            END_IF;
            arNodeProb[i] := rV;
            nEvalCnt := nEvalCnt + 1;
        END_IF;
    END_IF;
END_FOR;

rTopProb := arNodeProb[7];

END_FUNCTION_BLOCK
