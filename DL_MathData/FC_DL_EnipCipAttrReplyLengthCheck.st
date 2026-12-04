(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipAttrReplyLengthCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   Get_Attribute_Single(0x0E) 应答的服务数据长度校验：
 *   [类型码 1B][数据 N×元素宽]。本件只回答"这段数据能不能安全解析"。
 *   ① 校验四件事：是否够 1 字节类型码、数据是否够 1 个元素、是否**多了**、总长是否偶数；
 *   ② "多了"必须单独判——有的设备会回整个结构体（如 20 字节 Identity），此时按
 *      单元素解析只取到首元素，静默给错值比报错更危险；
 *   ③ 类型码必须与调用方按 EDS 期望的一致；不一致直接判失败，不做任何隐式转换
 *      （把 0xCA REAL 当 0xC4 DINT 读出来的数"看着像数"，排查成本极高）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.5.2 节
 *                         （Get_Attribute_Single 应答结构）、第 3-5.3 节（偶数长度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : nReplyLen 为**服务数据**长度（不含通用状态与扩展状态字）
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nReplyLen   : INT ｜ 服务数据字节数
// [IN ] nExpTypeCode: INT ｜ 按 EDS 期望的类型码（0xC1..0xCB / 0xD1..0xD4）
// [IN ] nExpElemSize: INT ｜ 期望元素字节数（1/2/4/8）
// [IN ] nReplyType  : INT ｜ 实际收到的类型码（nReplyLen≥1 时有效）
// [OUT] bOk         : BOOL ｜ 长度与类型都匹配，可解析首个元素
// [OUT] bShort      : BOOL ｜ 不足一个元素
// [OUT] bExtra      : BOOL ｜ 多于一个元素（结构体应答）
// [OUT] bTypeDiff   : BOOL ｜ 类型码不符
// [OUT] bOdd        : BOOL ｜ 总长为奇数（对端未补位，仅提示，不单独判失败）
// [RET] 可解析       : BOOL（= bOk）
// 计算口径 / formula: need = 1 + nExpElemSize；extra = nReplyLen > need
// 调用示例 / usage:
//   bOk := FC_DL_EnipCipAttrReplyLengthCheck(nReplyLen := 5, nExpTypeCode := 16#C4,
//            nExpElemSize := 4, nReplyType := 16#C4,
//            bOk => bG, bShort => bS, bExtra => bE, bTypeDiff => bD, bOdd => bO);
//   // 5 = 1 类型码 + 4 数据 → bOk=TRUE；bOdd=TRUE 仅提示未补位
//   // 6 = 1 + 4 + 1 字节补位 → 同样 bOk=TRUE（补位不计入“多”）
//   // 9 = 1 + 8 → bExtra=TRUE（对端回的是 8 字节元素或结构体，按 4 字节解析会错）
// 扫描周期 / scan:  每收一条属性应答调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipAttrReplyLengthCheck : BOOL
VAR_INPUT
    nReplyLen    : INT;
    nExpTypeCode : INT;
    nExpElemSize : INT;
    nReplyType   : INT;
END_VAR
VAR_OUTPUT
    bOk          : BOOL;
    bShort       : BOOL;
    bExtra       : BOOL;
    bTypeDiff    : BOOL;
    bOdd         : BOOL;
END_VAR
VAR
    nNeed        : INT;   // 逻辑长度 / logical length
    nLimit       : INT;   // 含补位上限 / upper limit incl. pad
    bSizeLegal   : BOOL;
END_VAR

FC_DL_EnipCipAttrReplyLengthCheck := FALSE;
bOk := FALSE; bShort := FALSE; bExtra := FALSE; bTypeDiff := FALSE; bOdd := FALSE;

// 段 1｜元素宽只允许 1/2/4/8（8 表示 LREAL/LINT；其他值是调用方传错，不是设备错）
bSizeLegal := (nExpElemSize = 1) OR (nExpElemSize = 2) OR (nExpElemSize = 4) OR (nExpElemSize = 8);
IF NOT bSizeLegal THEN
    FC_DL_EnipCipAttrReplyLengthCheck := FALSE;
    RETURN;
END_IF;

// 段 2｜长度为负视为帧错误
IF nReplyLen < 0 THEN
    bShort := TRUE;
    RETURN;
END_IF;

// 段 3｜逻辑长度 = 1 字节类型码 + 1 个元素；上限再加 1 字节补位（补位只为凑偶）
nNeed := 1 + nExpElemSize;
nLimit := nNeed + (nNeed MOD 2);

// 段 4｜奇数总长：对端没补位。多数协议栈容忍，故只置提示位、不据此判失败；
//       若随后出现解析错位，应优先怀疑此处（CPF 计数口径与对端不一致）
IF (nReplyLen MOD 2) <> 0 THEN
    bOdd := TRUE;
END_IF;

// 段 5｜长度下界
IF nReplyLen < nNeed THEN
    bShort := TRUE;
    FC_DL_EnipCipAttrReplyLengthCheck := FALSE;
    RETURN;
END_IF;

// 段 6｜长度上界：超出“逻辑长 + 补位”即判为结构体/宽元素应答
IF nReplyLen > nLimit THEN
    bExtra := TRUE;
END_IF;

// 段 7｜类型码核对（不做隐式转换）
IF nReplyType <> nExpTypeCode THEN
    bTypeDiff := TRUE;
END_IF;

bOk := (NOT bShort) AND (NOT bExtra) AND (NOT bTypeDiff);
FC_DL_EnipCipAttrReplyLengthCheck := bOk;
END_FUNCTION
