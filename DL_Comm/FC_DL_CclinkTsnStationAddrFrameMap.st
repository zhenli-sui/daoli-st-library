(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CclinkTsnStationAddrFrameMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CC-Link IE TSN 站号到循环帧内偏移的映射，含占用字数与越界保护。
 *   每站默认占用 RWr/RWw 各 nWordsPerStation 字，偏移 = (站号-1) * 每站字数。
 *   本件同时校验映射结果是否落在帧容量内——越界必须拒绝，否则会覆盖邻站数据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CC-Link IE TSN 循环区 RWr/RWw 按站连续编址的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 站号 1..120；每站字数 1..64；帧容量 1..8192 字；越界返回 bOk=FALSE
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nStationNo       : INT    ｜ 站号 1..120
// [IN  ] nWordsPerStation : INT    ｜ 每站占用字数
// [IN  ] nFrameCapacityWords : INT    ｜ 循环区总字数
// [OUT ] nWordOffset      : INT    ｜ 帧内字偏移（0 基）
// [OUT ] nByteOffset      : INT    ｜ 帧内字节偏移
// [OUT ] bOverflow        : BOOL   ｜ 映射越界
// [OUT ] bOk              : BOOL   ｜ 映射成功
// 计算口径 / formula: word_offset = (station-1)*words_per_station；end = word_offset+words_per_station-1；overflow = end >= capacity
// 调用示例 / usage:
//   bOk := FC_DL_CclinkTsnStationAddrFrameMap(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CclinkTsnStationAddrFrameMap : BOOL
VAR_INPUT
    nStationNo     : INT    ;  // 站号 1..120
    nWordsPerStation : INT    ;  // 每站占用字数
    nFrameCapacityWords : INT    ;  // 循环区总字数

END_VAR
VAR_OUTPUT
    nWordOffset    : INT    ;  // 帧内字偏移（0 基）
    nByteOffset    : INT    ;  // 帧内字节偏移
    bOverflow      : BOOL   ;  // 映射越界
    bOk            : BOOL   ;  // 映射成功

END_VAR
VAR
    nEndWord       : INT    ;  // 该站占用到的末字下标
END_VAR
VAR CONSTANT
    DL_CCLINK_MAX_STA : INT    := 120          ;  // 最大站号
    DL_BYTES_PER_WORD : INT    := 2            ;  // 每字字节数

END_VAR
    bOk := FALSE;
    bOverflow := FALSE;
    nWordOffset := 0;
    nByteOffset := 0;

    // 站号与每站字数先做域检查，非法输入直接拒绝而不是钳位
    IF (nStationNo < 1) OR (nStationNo > DL_CCLINK_MAX_STA) THEN
        RETURN;
    END_IF;
    IF (nWordsPerStation < 1) OR (nWordsPerStation > 64) THEN
        RETURN;
    END_IF;
    IF nFrameCapacityWords < 1 THEN
        RETURN;
    END_IF;

    // 线性映射：站号连续编址，中间不留空洞
    nWordOffset := (nStationNo - 1) * nWordsPerStation;
    nEndWord := nWordOffset + nWordsPerStation - 1;

    // 越界判定放在乘法之后：大站号 + 大字数会先溢出到帧外
    IF nEndWord >= nFrameCapacityWords THEN
        bOverflow := TRUE;
        nWordOffset := 0;
        nByteOffset := 0;
        RETURN;
    END_IF;

    // 字节偏移给底层缓冲直接寻址用，保持与字偏移同步
    nByteOffset := nWordOffset * DL_BYTES_PER_WORD;
    bOk := TRUE;
    FC_DL_CclinkTsnStationAddrFrameMap := bOk;
END_FUNCTION
