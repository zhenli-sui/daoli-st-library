(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrayDecode
 * 类型 (Type)           : FC（格雷码还原二进制）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：Gray code 反变换：累积异或 b ^= b>>1,2,4,8,16
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 编码器原始码还原为位置值；与 FC_DL_GrayEncode 成对使用
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : dwIn 格雷码；FC_DL_GrayDecode 返回二进制；nSteps 实际迭代次数
 * 设计约束 (Design)     : ① 倍增移位累积异或 5 步覆盖 32 位（1/2/4/8/16）；② 无循环展开，无平台专有指令
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] dwIn               : DWORD ｜ 原文无注
// [OUT  ] nSteps             : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : DWORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_GrayDecode(dwIn := 16#01, nSteps := 1, bValid := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrayDecode : DWORD
VAR_INPUT
    dwIn : DWORD;
END_VAR
VAR_OUTPUT
    nSteps : INT;
    bValid : BOOL;
END_VAR
VAR
    dwB  : DWORD;
    nSh  : INT;
END_VAR
dwB := dwIn;
nSh := 1;
WHILE nSh < 32 DO
    dwB := dwB XOR SHR(dwB, nSh);
    nSh := nSh * 2;
END_WHILE
nSteps := nSh;
bValid := TRUE;
FC_DL_GrayDecode := dwB;
END_FUNCTION
