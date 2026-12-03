(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SortShell
 * 类型 (Type)           : FC（希尔排序（定长 64，升降序可选））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：Shell sort（Donald Shell 1959；gap 折半序列 n/2,n/4,...,1）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 工艺曲线点集、采样序列的就地排序；64 元素内无额外缓冲
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : afData 待排数组（VAR_IN_OUT）；nCount 有效元素 1..64；bDesc TRUE 降序；nMoves 元素移动次数；bValid；wDiag 16#0001 计数非法
 * 设计约束 (Design)     : ① gap 折半插入，比较次数优于纯插入；② 全部 FOR/WHILE 升序遍历（本编译器不支持 DOWNTO）；③ 比较前重算条件，避免哨兵越界
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] bDesc              : BOOL := FALSE ｜ 原文无注
// [INOUT] afData             : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] nMoves             : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SortShell(nCount := 1, bDesc := TRUE, afData := aRef, nMoves := 1, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SortShell : BOOL
VAR_IN_OUT
    afData : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount : INT;
    bDesc  : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    nMoves : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i     : INT;
    j     : INT;
    n     : INT;
    gap   : INT;
    fTmp  : REAL;
    bCond : BOOL;
END_VAR
bValid := FALSE;
wDiag := 0;
nMoves := 0;
IF (nCount >= 1) AND (nCount <= 64) THEN
    n := nCount;
    gap := n / 2;
    WHILE gap > 0 DO
        i := gap;
        WHILE i < n DO
            fTmp := afData[i];
            j := i;
            bCond := FALSE;
            IF j >= gap THEN
                IF bDesc THEN
                    bCond := (afData[j - gap] < fTmp);
                ELSE
                    bCond := (afData[j - gap] > fTmp);
                END_IF
            END_IF
            WHILE (j >= gap) AND bCond DO
                afData[j] := afData[j - gap];
                j := j - gap;
                nMoves := nMoves + 1;
                bCond := FALSE;
                IF j >= gap THEN
                    IF bDesc THEN
                        bCond := (afData[j - gap] < fTmp);
                    ELSE
                        bCond := (afData[j - gap] > fTmp);
                    END_IF
                END_IF
            END_WHILE
            afData[j] := fTmp;
            i := i + 1;
        END_WHILE
        gap := gap / 2;
    END_WHILE
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
END_IF
FC_DL_SortShell := bValid;
END_FUNCTION
