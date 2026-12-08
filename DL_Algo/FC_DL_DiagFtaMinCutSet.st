(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFtaMinCutSet
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   故障树分析：k-out-of-n 表决结构的最小割集阶数与个数。
 *   k/n 表决的最小割集就是所有 (n−k+1) 元子集——任一子集全部失效即系统失效。
 *   个数 = C(n, n−k+1)，本件用整数累乘计算，n ≤ 10 时不溢出 DINT。
 *   阶数即最小割集大小，是系统冗余度的直接度量：阶数越高越抗单点失效。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61025 故障树分析中 k-out-of-n 表决门最小割集性质
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : n 1..10；k 1..n；输出阶数、个数与冗余度判定
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nTotal             : INT    ｜ 单元总数 n
// [IN  ] nRequired          : INT    ｜ 至少需要正常的个数 k
// [OUT ] nOrder             : INT    ｜ 最小割集阶数
// [OUT ] nCount             : DINT   ｜ 最小割集个数 C(n,n-k+1)
// [OUT ] bSinglePoint       : BOOL   ｜ 存在单点失效（阶数=1）
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: order = n-k+1；count = C(n, order) = n!/(order!(n-order)!)
// 调用示例 / usage:
//   bOk := FC_DL_DiagFtaMinCutSet(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagFtaMinCutSet : BOOL
VAR_INPUT
    nTotal         : INT    ;  // 单元总数 n
    nRequired      : INT    ;  // 至少需要正常的个数 k

END_VAR
VAR_OUTPUT
    nOrder         : INT    ;  // 最小割集阶数
    nCount         : DINT   ;  // 最小割集个数 C(n,n-k+1)
    bSinglePoint   : BOOL   ;  // 存在单点失效（阶数=1）
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    i              : INT    ;  // 循环变量
    nR             : INT    ;  // 组合取数 r
    nNum           : DINT   ;  // 组合分子
    nDen           : DINT   ;  // 组合分母
END_VAR
VAR CONSTANT
    DL_MAX_UNITS         : INT    := 10         ;  // 支持的最大单元数

END_VAR
    bOk := FALSE;
    nOrder := 0;
    nCount := 0;
    bSinglePoint := FALSE;

    // 域检查：n 上限 10 是为了让组合数留在 DINT 内（C(10,5)=252）
    IF (nTotal < 1) OR (nTotal > DL_MAX_UNITS) THEN
        RETURN;
    END_IF;
    IF (nRequired < 1) OR (nRequired > nTotal) THEN
        RETURN;
    END_IF;

    // 最小割集阶数 = 需要失效的单元数 = n-k+1
    nOrder := nTotal - nRequired + 1;

    // 组合数 C(n, order)，用逐项累乘再除，避免阶乘溢出
    nR := nOrder;
    IF nR > (nTotal - nR) THEN
        nR := nTotal - nR;   // 取较小一侧，减少迭代次数
    END_IF;
    nNum := 1;
    nDen := 1;
    FOR i := 1 TO nR DO
        nNum := nNum * INT_TO_DINT(nTotal - nR + i);
        nDen := nDen * INT_TO_DINT(i);
    END_FOR;
    nCount := nNum / nDen;

    // 阶数 1 意味着任一单元失效即系统失效，属单点失效结构
    IF nOrder = 1 THEN
        bSinglePoint := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagFtaMinCutSet := bOk;
END_FUNCTION
