(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimVerdictAggregate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   把一串单项判定结果汇总成一个总判：支持与（全通过）、或（任一通过）、
 *   多数（过半通过）三种口径，并给出**首个失败项序号**与失败计数。
 *   ① 三种口径必须显式选，不设默认：现场"全通过"与"任一通过"的结论完全相反，
 *      默认值会把口径错误藏进结果里；
 *   ② 首因取"最小失败序号"而不是"最后一个失败项"——排查要从流程最上游的失败
 *      开始看，后面的失败往往只是前面的连带；
 *   ③ 未使用的数组槽（序号 > nCount）一律忽略，不把初值 FALSE 当失败计入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 布尔聚合语义，
 *                         与 ISO 9001 第 8.6 节"放行准则须明示"的可追溯要求
 *                         （判据口径必须由调用方显式声明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BOOL/INT
 * 接口约定 (Contract)   : 1 ≤ nCount ≤ 16；nMode ∈ {1,2,3}
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] abPass   : ARRAY[1..16] OF BOOL ｜ 各单项判定结果
// [IN ] nCount   : INT ｜ 有效项数 1..16
// [IN ] nMode    : INT ｜ 1=全部通过 2=任一通过 3=过半通过
// [OUT] bVerdict : BOOL ｜ 总判
// [OUT] nFailCnt : INT ｜ 失败项数
// [OUT] nFirstFail: INT ｜ 首个失败项序号（无失败为 0）
// [OUT] bBad     : BOOL ｜ 入参非法
// [RET] 有效     : BOOL（= NOT bBad）
// 计算口径 / formula: mode1: fail=0；mode2: pass≥1；mode3: fail*2 < n（严格过半通过）
// 调用示例 / usage:
//   // 4 项、只有第 3 项失败，按"全部通过"汇总
//   bOk := FC_DL_SimVerdictAggregate(abPass := aRes, nCount := 4, nMode := 1,
//            bVerdict => bV, nFailCnt => nF, nFirstFail => nFF, bBad => bB);
//   // → bV=FALSE、nF=1、nFF=3
// 扫描周期 / scan:  每次汇总调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimVerdictAggregate : BOOL
VAR_INPUT
    abPass     : ARRAY[1..16] OF BOOL;
    nCount     : INT;
    nMode      : INT;
END_VAR
VAR_OUTPUT
    bVerdict   : BOOL;
    nFailCnt   : INT;
    nFirstFail : INT;
    bBad       : BOOL;
END_VAR
VAR
    i          : INT;
    nPassCnt   : INT;
END_VAR
VAR CONSTANT
    DL_ITEM_MAX : INT := 16;
END_VAR

FC_DL_SimVerdictAggregate := FALSE;
bVerdict := FALSE; nFailCnt := 0; nFirstFail := 0; bBad := FALSE;

// 段 1｜入参校验
IF (nCount < 1) OR (nCount > DL_ITEM_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nMode < 1) OR (nMode > 3) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜统计（只看 1..nCount，未用槽不计）
nPassCnt := 0;
FOR i := 1 TO nCount DO
    IF abPass[i] THEN
        nPassCnt := nPassCnt + 1;
    ELSE
        nFailCnt := nFailCnt + 1;
        IF nFirstFail = 0 THEN
            nFirstFail := i;      // 最小失败序号 = 首因
        END_IF;
    END_IF;
END_FOR;

// 段 3｜按口径出总判
CASE nMode OF
    1:                                  // 全部通过
        bVerdict := (nFailCnt = 0);
    2:                                  // 任一通过
        bVerdict := (nPassCnt >= 1);
    3:                                  // 过半通过：失败数严格小于一半
        bVerdict := (nFailCnt * 2) < nCount;
ELSE
    bBad := TRUE;
END_CASE;

FC_DL_SimVerdictAggregate := NOT bBad;
END_FUNCTION
