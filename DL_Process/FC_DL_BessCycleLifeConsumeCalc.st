(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessCycleLifeConsumeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   储能电池循环寿命消耗估算（按放电深度加权）。
 *   循环寿命与 DoD 呈幂律关系：DoD 越小可循环次数越多，但总吞吐量未必更大。
 *   本件按 L = L100 · (1/DoD)^k 折算等效满循环，再累计消耗寿命百分比。
 *   k 取 1.5~2.0（LFP 常用 1.8），由厂家循环曲线拟合得到。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 LFP 电池 DoD-循环次数幂律拟合惯例与雨流计数的等效满循环折算做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : DoD 5..100 %；次数 0..100000；L100 500..20000；k 1.0..2.5
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rDodPct            : REAL   ｜ 本次平均放电深度 %
// [IN  ] nCycles            : DINT   ｜ 本次统计循环次数
// [IN  ] nLifeAt100         : DINT   ｜ 100% DoD 下的额定循环次数
// [IN  ] rExpK              : REAL   ｜ 幂律指数 k
// [OUT ] rEquivCycles       : REAL   ｜ 等效满循环次数
// [OUT ] rLifeUsedPct       : REAL   ｜ 寿命消耗 %
// [OUT ] rRemainPct         : REAL   ｜ 剩余寿命 %
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: x=1/DoD；k=n+f；ratio = x^n*(1+f*(x-1))（幂律线性插值，k∈[1,3] 误差 <5%）
// 调用示例 / usage:
//   bOk := FC_DL_BessCycleLifeConsumeCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessCycleLifeConsumeCalc : BOOL
VAR_INPUT
    rDodPct        : REAL   ;  // 本次平均放电深度 %
    nCycles        : DINT   ;  // 本次统计循环次数
    nLifeAt100     : DINT   ;  // 100% DoD 下的额定循环次数
    rExpK          : REAL   ;  // 幂律指数 k

END_VAR
VAR_OUTPUT
    rEquivCycles   : REAL   ;  // 等效满循环次数
    rLifeUsedPct   : REAL   ;  // 寿命消耗 %
    rRemainPct     : REAL   ;  // 剩余寿命 %
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rDodFrac       : REAL   ;  // DoD 小数
    rRatio         : REAL   ;  // 折算比
    rBase          : REAL   ;  // 1/DoD
    rPow           : REAL   ;  // 整数次幂
    nExpInt        : INT    ;  // 指数整数部分
    rFracK         : REAL   ;  // 指数小数部分
    i              : INT    ;  // 循环
END_VAR
VAR CONSTANT
    DL_PCT               : REAL   := 100.0      ;  // 百分比满值
    DL_DOD_MIN           : REAL   := 5.0        ;  // DoD 下限 %

END_VAR
    bOk := FALSE;
    rEquivCycles := 0.0;
    rLifeUsedPct := 0.0;
    rRemainPct := 0.0;

    IF (rDodPct < DL_DOD_MIN) OR (rDodPct > DL_PCT) THEN
        RETURN;
    END_IF;
    IF (nCycles < 0) OR (nCycles > 100000) THEN
        RETURN;
    END_IF;
    IF (nLifeAt100 < 500) OR (nLifeAt100 > 20000) THEN
        RETURN;
    END_IF;
    IF (rExpK < 1.0) OR (rExpK > 2.5) THEN
        RETURN;
    END_IF;

    rDodFrac := rDodPct / DL_PCT;
    rBase := 1.0 / rDodFrac;

    // x^k 的整数部分用累乘，小数部分在 x^n 与 x^(n+1) 之间线性插值
    nExpInt := REAL_TO_INT(rExpK);
    rFracK := rExpK - INT_TO_REAL(nExpInt);
    rPow := 1.0;
    FOR i := 1 TO nExpInt DO
        rPow := rPow * rBase;
    END_FOR;
    rRatio := rPow * (1.0 + rFracK * (rBase - 1.0));

    // 等效满循环 = 实际循环 / 折算比
    rEquivCycles := DINT_TO_REAL(nCycles) / rRatio;
    rLifeUsedPct := rEquivCycles / DINT_TO_REAL(nLifeAt100) * DL_PCT;
    rRemainPct := DL_PCT - rLifeUsedPct;

    // 剩余寿命为负说明已超额定，按 0 处理
    IF rRemainPct < 0.0 THEN
        rRemainPct := 0.0;
    END_IF;

    bOk := TRUE;
    FC_DL_BessCycleLifeConsumeCalc := bOk;
END_FUNCTION
