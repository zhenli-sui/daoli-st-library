(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCpfItemScan
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   CPF 项链遍历：从"项数"字段起逐项跳过（类型 2 + 长度 2 + 数据），定位最后一个
 *   数据项（0x00B2 未连接数据 / 0x00A1 已连接数据）的偏移与长度。
 *   ① 遍历不能按固定偏移硬算：空地址项长度 0、连接地址项长度 4、数据项长度随报文
 *      变化，只有逐项累加才不跑偏；
 *   ② 项数声明与实收字节数必须自洽：累加越界即判坏帧，绝不允许越界读（可致 PLC
 *      数组越界停机）；
 *   ③ 已连接数据项（0x00A1）长度含 2 字节序号，本件原样返回，序号剥离交上层。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2, Chapter 2 第 2-6.1 节（项链结构）与
 *                         第 2-6.2 节（各 Item Type 的长度约定）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 起始位置为"项数"字段（不是封装头）；nBufLen 为该区实收字节
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN_OUT] abyBuf     : ARRAY[0..511] OF BYTE ｜ CPF 数据区（只读遍历）
// [IN ] nBufLen       : DINT ｜ 该区实收字节数（含 2 字节项数）
// [OUT] nItemCount    : INT  ｜ 声明项数
// [OUT] nDataType     : INT  ｜ 末个数据项类型 0x00A1/0x00B2（无数据项则 0）
// [OUT] nDataOffset   : INT  ｜ 数据载荷起始偏移（相对 abyBuf[0]）
// [OUT] nDataLen      : DINT ｜ 数据载荷长度（已剔除 2 字节项头）
// [OUT] bBad          : BOOL ｜ 越界 / 项数超 16 / 无数据项
// [RET] 成功          : BOOL
// 计算口径 / formula: OFFSET(k+1) = OFFSET(k) + 4 + LEN(k)；DATA = 末项数据区
// 调用示例 / usage:
//   bOk := FC_DL_EnipCpfItemScan(abyBuf := aCpf, nBufLen := diN, nItemCount => nCnt,
//            nDataType => nT, nDataOffset => nOff, nDataLen => nDL, bBad => bB);
// 扫描周期 / scan:  每收一帧解一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；数组固定上界，无 VLA 透传
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCpfItemScan : BOOL
VAR_IN_OUT
    abyBuf      : ARRAY[0..511] OF BYTE;   // CPF 区 / CPF block
END_VAR
VAR_INPUT
    nBufLen     : DINT;    // 区长度 / Block length
END_VAR
VAR_OUTPUT
    nItemCount  : INT;     // 项数 / Item count
    nDataType   : INT;     // 数据项类型 / Data item type
    nDataOffset : INT;     // 载荷偏移 / Payload offset
    nDataLen    : DINT;    // 载荷长度 / Payload length
    bBad        : BOOL;    // 坏帧 / Bad frame
END_VAR
VAR
    i           : INT;     // 项序号 / Item index
    nOff        : DINT;    // 当前偏移 / Current offset
    nType       : INT;     // 当前类型 / Current type
    nLen        : DINT;    // 当前长度 / Current length
    nCount      : INT;     // 声明项数 / Declared items
    nFound      : BOOL;    // 是否已找到数据项 / Data item found
END_VAR
VAR CONSTANT
    DL_ITEM_HDR : DINT := 4;      // 项头 / Item header size
    DL_ITEM_MAX : INT  := 16;     // 项数上限 / Max items per frame
END_VAR

FC_DL_EnipCpfItemScan := FALSE;
nItemCount := 0; nDataType := 0; nDataOffset := 0; nDataLen := 0;
bBad := FALSE; nFound := FALSE;

// 段 1｜至少要有 2 字节项数
IF nBufLen < 2 THEN
    bBad := TRUE;
    RETURN;
END_IF;

nCount := BYTE_TO_INT(abyBuf[0]) + BYTE_TO_INT(abyBuf[1]) * 256;
nItemCount := nCount;

// 段 2｜项数为 0 或超上限：前者无意义，后者必是误码（真实报文 ≤ 4 项）
IF (nCount < 1) OR (nCount > DL_ITEM_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜逐项累加：每步先校边界再读，杜绝越界
nOff := 2;
FOR i := 1 TO nCount DO
    IF (nOff + DL_ITEM_HDR) > nBufLen THEN
        bBad := TRUE;          // 项头都不完整
        RETURN;
    END_IF;
    nType := BYTE_TO_INT(abyBuf[nOff]) + BYTE_TO_INT(abyBuf[nOff + 1]) * 256;
    nLen  := BYTE_TO_INT(abyBuf[nOff + 2]) + BYTE_TO_INT(abyBuf[nOff + 3]) * 256;
    IF (nOff + DL_ITEM_HDR + nLen) > nBufLen THEN
        bBad := TRUE;          // 声明长度超出实收
        RETURN;
    END_IF;

    IF (nType = 16#00A1) OR (nType = 16#00B2) THEN
        nDataType   := nType;
        nDataOffset := DINT_TO_INT(nOff + DL_ITEM_HDR);
        nDataLen    := nLen;
        nFound      := TRUE;
    END_IF;

    nOff := nOff + DL_ITEM_HDR + nLen;
END_FOR;

// 段 4｜没有任何数据项：结构合法但对上层无用，按坏帧上报（不静默返回零长）
IF NOT nFound THEN
    bBad := TRUE;
    RETURN;
END_IF;

FC_DL_EnipCpfItemScan := TRUE;
END_FUNCTION
