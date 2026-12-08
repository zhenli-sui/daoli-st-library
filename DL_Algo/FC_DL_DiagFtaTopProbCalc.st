(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFtaTopProbCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   故障树顶事件概率：k-out-of-n 表决结构、单元失效概率相同时的精确解。
 *   P_top = Σ_{i=k..n} C(n,i)·p^i·(1−p)^(n−i)。
 *   该式假设单元独立同分布，实际工程中要警惕共因失效——本件在输出里
 *   给出共因修正提示位（p>0.1 时提示独立假设可能偏乐观）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61025 与二项分布可靠性模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : n 1..10；k 1..n；p 0..1；输出顶事件概率与共因提示
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nTotal             : INT    ｜ 单元总数 n
// [IN  ] nRequired          : INT    ｜ 需要正常的个数 k
// [IN  ] rUnitProb          : REAL   ｜ 单元失效概率 p
// [OUT ] rTopProb           : REAL   ｜ 顶事件失效概率
// [OUT ] rReliability       : REAL   ｜ 系统可靠度 1−P
// [OUT ] bCcfCaution        : BOOL   ｜ p 偏高，独立假设存疑
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: P = Σ C(n,i) p^i (1-p)^(n-i), i=k..n
// 调用示例 / usage:
//   bOk := FC_DL_DiagFtaTopProbCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFtaTopProbCalc : BOOL
VAR_INPUT
    nTotal         : INT    ;  // 单元总数 n
    nRequired      : INT    ;  // 需要正常的个数 k
    rUnitProb      : REAL   ;  // 单元失效概率 p

END_VAR
VAR_OUTPUT
    rTopProb       : REAL   ;  // 顶事件失效概率
    rReliability   : REAL   ;  // 系统可靠度 1−P
    bCcfCaution    : BOOL   ;  // p 偏高，独立假设存疑
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    i              : INT    ;  // 循环变量
    j              : INT    ;  // 内层循环
    nComb          : DINT   ;  // 组合数
    rPk            : REAL   ;  // p^i
    rQk            : REAL   ;  // (1-p)^(n-i)
    rTerm          : REAL   ;  // 单项
END_VAR
VAR CONSTANT
    DL_MAX_UNITS         : INT    := 10         ;  // 支持的最大单元数
    DL_CCF_P             : REAL   := 0.1        ;  // 共因提示阈值

END_VAR
    bOk := FALSE;
    rTopProb := 0.0;
    rReliability := 0.0;
    bCcfCaution := FALSE;

    IF (nTotal < 1) OR (nTotal > DL_MAX_UNITS) THEN
        RETURN;
    END_IF;
    IF (nRequired < 1) OR (nRequired > nTotal) THEN
        RETURN;
    END_IF;
    IF (rUnitProb < 0.0) OR (rUnitProb > 1.0) THEN
        RETURN;
    END_IF;

    // 逐项累加二项尾概率；幂次用循环乘，避免依赖 ** 的整数/实数重载差异
    FOR i := nRequired TO nTotal DO
        // 组合数 C(n,i)
        nComb := 1;
        FOR j := 1 TO i DO
            nComb := nComb * INT_TO_DINT(nTotal - i + j) / INT_TO_DINT(j);
        END_FOR;
        // p^i
        rPk := 1.0;
        FOR j := 1 TO i DO
            rPk := rPk * rUnitProb;
        END_FOR;
        // (1-p)^(n-i)
        rQk := 1.0;
        FOR j := 1 TO (nTotal - i) DO
            rQk := rQk * (1.0 - rUnitProb);
        END_FOR;
        rTerm := DINT_TO_REAL(nComb) * rPk * rQk;
        rTopProb := rTopProb + rTerm;
    END_FOR;

    // 概率上限钳位，防浮点累加误差超过 1
    IF rTopProb > 1.0 THEN
        rTopProb := 1.0;
    END_IF;
    rReliability := 1.0 - rTopProb;

    // 单元失效率偏高时，独立假设会低估顶事件（共因失效未计入）
    IF rUnitProb > DL_CCF_P THEN
        bCcfCaution := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagFtaTopProbCalc := bOk;
END_FUNCTION
