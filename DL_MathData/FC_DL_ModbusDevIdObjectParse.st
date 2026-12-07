(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusDevIdObjectParse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 设备识别
 * 功能 (Function)       :
 *   解析「读设备识别码」响应 PDU（功能码 0x2B，MEI 类型 0x0E）。
 *   报文结构：MEI(1) + ReadDevId(1) + ConformityLevel(1) + MoreFollows(1)
 *            + NextObjectId(1) + NumberOfObjects(1) + N×[ObjectId(1) Len(1) Value(Len)]
 *   做三件事：① 对象个数与长度自洽（Σ(2+Len) = 剩余字节）；
 *   ② ObjectId 必须严格递增（厂商常把 0x00/0x01/0x02 混序发，混序会让
 *      按序拼接的客户端把 ProductCode 当成 VendorName 显示）；
 *   ③ 判定标准对象组是否齐全（0x00 VendorName / 0x01 ProductCode /
 *      0x02 MajorMinorRevision 三件为「基本设备识别」的最小集）。
 *   为什么不自带字符串解码：IEC ST 的 STRING 在不同平台有 80/255 字节两种默认长度，
 *   本件只输出对象边界与偏移，字符串拼接交给上层按目标平台处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.21 节（0x2B/0x0E Read Device Identification）
 *                         及 Modbus 组织《Device Identification》对象 ID 表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL/BYTE
 * 接口约定 (Contract)   : 只解析，不做 I/O；输入缓冲长度不足时置 bStructOk=FALSE，
 *                         输出偏移量一律指向调用方缓冲，不复制数据
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aPdu      : ARRAY[0..63] OF BYTE ｜ 响应 PDU 全字节（含功能码 0x2B）
// [IN ] nLen      : INT ｜ aPdu 有效字节数（调用方实测长度）
// [IN ] nFirstObj : INT ｜ aPdu 中第一个对象的起始下标（通常 7）
// [OUT] bStructOk : BOOL｜ 个数×长度与报文长度自洽且 ID 严格递增
// [OUT] nObjCount : INT ｜ 本帧对象个数（Number of Objects 字段）
// [OUT] nNextId   : INT ｜ MoreFollows=0xFF 时的续读起始对象 ID，否则 0
// [OUT] bMore     : BOOL｜ 是否还有后续帧（0xFF=还有）
// [OUT] nStdMask  : INT ｜ 位图：bit0=有 0x00，bit1=有 0x01，bit2=有 0x02
// [OUT] nFirstOff : INT ｜ 第一个对象的 Value 起始下标（越界时为 -1）
// [OUT] nBadAt    : INT ｜ 首个不自洽位置的对象序号（0 基），全对为 -1
// 计算口径 / formula: 剩余字节 nRem = nLen - nFirstObj；逐对象累加 need += 2 + Len
// 调用示例 / usage:
//   bOk := FC_DL_ModbusDevIdObjectParse(aPdu := aRsp, nLen := nRspLen, nFirstObj := 7,
//            bStructOk => bS, nObjCount => nC, nNextId => nNext, bMore => bM,
//            nStdMask => nMask, nFirstOff => nOff, nBadAt => nBad);
//   IF bS AND (nMask = 7) THEN bBasicIdComplete := TRUE; END_IF
// 扫描周期 / scan:  收到 0x2B 响应后单次调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusDevIdObjectParse : BOOL
VAR_INPUT
    aPdu      : ARRAY[0..63] OF BYTE;
    nLen      : INT;
    nFirstObj : INT;
END_VAR
VAR_OUTPUT
    bStructOk : BOOL;
    nObjCount : INT;
    nNextId   : INT;
    bMore     : BOOL;
    nStdMask  : INT;
    nFirstOff : INT;
    nBadAt    : INT;
END_VAR
VAR
    i         : INT;
    nPos      : INT;
    nRem      : INT;
    nObjId    : INT;
    nObjLen   : INT;
    nPrevId   : INT;
    nNeed     : INT;
    bAsc      : BOOL;
END_VAR

bStructOk := FALSE;
nObjCount := 0;
nNextId   := 0;
bMore     := FALSE;
nStdMask  := 0;
nFirstOff := -1;
nBadAt    := -1;

// 段 1｜最小报文长度：功能码 + MEI + 读码 + 一致性 + 续帧 + 下一 ID + 对象个数 = 7
//   先把 nLen 钳到缓冲容量 64：调用方若把"帧长"传成 200，后面的 aPdu[nPos] 会越界
//   （AUTHOR-R144 自审修正；IEC 不对数组下标做运行期检查，越界即内存踩踏）
IF nLen > 64 THEN
    nLen := 64;
END_IF;
IF (nLen < 7) OR (nFirstObj < 7) OR (nFirstObj > nLen) THEN
    nBadAt := 0;
    FC_DL_ModbusDevIdObjectParse := FALSE;
    RETURN;
END_IF;

// 段 2｜MEI 类型必须为 0x0E，否则不是设备识别响应（可能是 0x0D CANopen 查询）
IF BYTE_TO_INT(aPdu[1]) <> 14 THEN
    nBadAt := 0;
    FC_DL_ModbusDevIdObjectParse := FALSE;
    RETURN;
END_IF;

nObjCount := BYTE_TO_INT(aPdu[5]);
bMore     := (aPdu[3] = 16#FF);
IF bMore THEN
    nNextId := BYTE_TO_INT(aPdu[4]);
ELSE
    nNextId := 0;
END_IF;

nRem  := nLen - nFirstObj;
nPos  := nFirstObj;
nNeed := 0;
nPrevId := -1;
bAsc  := TRUE;

// 段 3｜逐对象累加：每个对象固定 2 字节头（ID + 长度），长度可为 0（空对象合法）
FOR i := 0 TO 15 DO
    IF (i >= nObjCount) THEN
        EXIT;
    END_IF;
    IF (nPos + 1) > (nLen - 1) THEN
        nBadAt := i;
        bAsc := FALSE;
        EXIT;
    END_IF;
    nObjId  := BYTE_TO_INT(aPdu[nPos]);
    nObjLen := BYTE_TO_INT(aPdu[nPos + 1]);
    // ID 必须严格递增：等号也算错（同 ID 重复出现会让拼接器覆盖前值）
    IF nObjId <= nPrevId THEN
        nBadAt := i;
        bAsc := FALSE;
        EXIT;
    END_IF;
    nPrevId := nObjId;
    // 对象 0x00/0x01/0x02 分别对应位图 bit0/bit1/bit2（用 CASE，避免平台对 ** 支持不一）
    CASE nObjId OF
        0: nStdMask := nStdMask OR 1;
        1: nStdMask := nStdMask OR 2;
        2: nStdMask := nStdMask OR 4;
    ELSE
        ;
    END_CASE;
    IF i = 0 THEN
        nFirstOff := nPos + 2;
    END_IF;
    nPos  := nPos + 2 + nObjLen;
    nNeed := nNeed + 2 + nObjLen;
    IF nPos > nLen THEN
        nBadAt := i;
        bAsc := FALSE;
        EXIT;
    END_IF;
END_FOR;

// 段 4｜自洽判定：声明长度必须刚好等于剩余字节（多出的尾部字节说明客户端切帧错位）
IF bAsc AND (nObjCount > 0) AND (nNeed = nRem) THEN
    bStructOk := TRUE;
ELSE
    IF nBadAt < 0 THEN
        nBadAt := nObjCount;
    END_IF;
    bStructOk := FALSE;
END_IF;

FC_DL_ModbusDevIdObjectParse := bStructOk;
END_FUNCTION
