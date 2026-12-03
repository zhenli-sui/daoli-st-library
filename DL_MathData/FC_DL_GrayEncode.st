(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrayEncode
 * 类型 (Type)           : FC（二进制转格雷码）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：Gray code（Frank Gray 1953）：g = b XOR (b SHR 1)
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 绝对值编码器位置解码、单比特跳变传输（防多位同时翻转误码）
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : dwBin 二进制码；FC_DL_GrayEncode 返回格雷码；dwGray 同步输出
 * 设计约束 (Design)     : ① 单次异或移位，O(1)；② 位宽 32 位全域
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] dwBin              : DWORD ｜ 原文无注
// [OUT  ] dwGray             : DWORD ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : DWORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_GrayEncode(dwBin := 16#01, dwGray := 16#01, bValid := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrayEncode : DWORD
VAR_INPUT
    dwBin : DWORD;
END_VAR
VAR_OUTPUT
    dwGray : DWORD;
    bValid : BOOL;
END_VAR
dwGray := dwBin XOR SHR(dwBin, 1);
bValid := TRUE;
FC_DL_GrayEncode := dwGray;
END_FUNCTION
