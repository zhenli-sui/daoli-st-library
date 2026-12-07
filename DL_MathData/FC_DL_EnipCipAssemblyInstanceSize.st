(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipAssemblyInstanceSize
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   Assembly 实例（类 0x04）的 I/O 尺寸一致性校验。Connection Point 里声明了
 *   O→T 与 T→O 的字节数，而 Assembly 实例的 Data 属性实际长度必须与之匹配，
 *   否则连接建立后表现为"数据流在跑但内容错位"——因为双方对同一段字节的切分不同。
 *   三条判据：
 *     ① 尺寸落在 CIP 允许区间（1..65535，且 Class 1 实际常用 ≤509 字节/方向）；
 *     ② O→T 与 T→O 不得同时为 0（无数据的连接没有存在意义，多半是组态漏填）；
 *     ③ 声明尺寸与实例实际长度必须相等（不是"≤"）；不等时给出差值符号，
 *        正值表示声明比实际大（对端会补 0 → 错位），负值表示实际更大（截断）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-6.4 节
 *                         （Connection Point 尺寸语义）、第 3-5.5 节（Assembly Data 属性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 尺寸单位统一为字节；位级 I/O 须由调用方先行按 8 位对齐折算。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nDecO2T  : INT ｜ 连接点声明的 O→T 字节数
// [IN ] nDecT2O  : INT ｜ 连接点声明的 T→O 字节数
// [IN ] nActO2T  : INT ｜ Assembly 实例 O→T 实际长度
// [IN ] nActT2O  : INT ｜ Assembly 实例 T→O 实际长度
// [OUT] bValid   : BOOL｜ 尺寸合法（区间 + 非同零）
// [OUT] bMatch   : BOOL｜ 声明与实际完全一致
// [OUT] nDiffO2T : INT ｜ 声明 − 实际（O→T）
// [OUT] nDiffT2O : INT ｜ 声明 − 实际（T→O）
// [OUT] bTooLarge: BOOL｜ 超过 509 字节/方向（Class 1 常见上限，需确认对端支持大帧）
// 计算口径 / formula: diff = declared − actual
// 调用示例 / usage:
//   bM := FC_DL_EnipCipAssemblyInstanceSize(nDecO2T := 32, nDecT2O := 64,
//           nActO2T := 32, nActT2O := 64, bValid => bV, bMatch => bMat,
//           nDiffO2T => nD1, nDiffT2O => nD2, bTooLarge => bTL);
//   // 32/64 与实例一致 → bMatch=TRUE；若实例实为 68 字节，nDiffT2O=-4 → 数据会被截断
// 扫描周期 / scan:  组态审核与连接建立前调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipAssemblyInstanceSize : BOOL
VAR_INPUT
    nDecO2T : INT;
    nDecT2O : INT;
    nActO2T : INT;
    nActT2O : INT;
END_VAR
VAR_OUTPUT
    bValid    : BOOL;
    bMatch    : BOOL;
    nDiffO2T  : INT;
    nDiffT2O  : INT;
    bTooLarge : BOOL;
END_VAR

bValid := FALSE; bMatch := FALSE; nDiffO2T := 0; nDiffT2O := 0; bTooLarge := FALSE;

// 段 1｜区间校验：0 与负值都不合法（0 只能出现在"该方向无数据"且另一方向有数据的情形，
//        由段 2 统一判）
IF (nDecO2T < 0) OR (nDecT2O < 0) OR (nActO2T < 0) OR (nActT2O < 0) THEN
    FC_DL_EnipCipAssemblyInstanceSize := FALSE;
    RETURN;
END_IF;
IF (nDecO2T > 65535) OR (nDecT2O > 65535) THEN
    FC_DL_EnipCipAssemblyInstanceSize := FALSE;
    RETURN;
END_IF;

// 段 2｜两方向不得同时为 0
IF (nDecO2T = 0) AND (nDecT2O = 0) THEN
    FC_DL_EnipCipAssemblyInstanceSize := FALSE;
    RETURN;
END_IF;
bValid := TRUE;

// 段 3｜差值（声明 − 实际），符号即诊断方向
nDiffO2T := nDecO2T - nActO2T;
nDiffT2O := nDecT2O - nActT2O;
bMatch := (nDiffO2T = 0) AND (nDiffT2O = 0);

// 段 4｜大帧提示：509 字节为 Class 1 常见上限（CIP 未强制，但对端实现普遍如此）
IF (nDecO2T > 509) OR (nDecT2O > 509) THEN
    bTooLarge := TRUE;
END_IF;

FC_DL_EnipCipAssemblyInstanceSize := bValid;
END_FUNCTION
