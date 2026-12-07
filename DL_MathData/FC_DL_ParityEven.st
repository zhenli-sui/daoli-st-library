(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ParityEven
 * 类型 (Type)           : FC（偶校验与置位数统计）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：even parity / Hamming weight（Hamming 1950）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 串口 8E1 校验位生成、HMI 通信位宽自检
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : dwWord 待校验字；nBits 置位个数；bEven 置位数为偶；FC_DL_ParityEven 返回 bEven
 * 设计约束 (Design)     : ① 逐位右移统计，32 次上限；② bEven=(nBits MOD 2)=0，奇校验取反即可
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] dwWord             : DWORD ｜ 原文无注
// [OUT  ] nBits              : INT ｜ 原文无注
// [OUT  ] bEven              : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ParityEven(dwWord := 16#01, nBits := 1, bEven := TRUE, bValid := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ParityEven : BOOL
VAR_INPUT
    dwWord : DWORD;
END_VAR
VAR_OUTPUT
    nBits : INT;
    bEven : BOOL;
    bValid : BOOL;
END_VAR
VAR
    dwT : DWORD;
    n   : INT;
END_VAR
dwT := dwWord;
n := 0;
WHILE dwT <> 0 DO
    IF (dwT AND 16#00000001) <> 0 THEN
        n := n + 1;
    END_IF
    dwT := SHR(dwT, 1);
END_WHILE
nBits := n;
bEven := ((n MOD 2) = 0);
bValid := TRUE;
FC_DL_ParityEven := bEven;
END_FUNCTION
