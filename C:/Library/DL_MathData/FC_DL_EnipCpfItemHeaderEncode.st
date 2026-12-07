(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCpfItemHeaderEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   CIP 公共包格式（Common Packet Format, CPF）单项头编码：类型 2 字节 + 长度 2 字节，
 *   小端。CPF 是封装层数据区里"装东西的盒子"，EtherNet/IP 的每条报文都是若干个盒子
 *   首尾相接。
 *   ① 类型码决定盒子语义：0x0000 空地址、0x000C 已连接地址、0x00A1 已连接数据、
 *      0x00B2 未连接数据；填错类型对端会按"地址项"解读数据区，直接报连接错误；
 *   ② 长度只统计盒内数据，不含这 4 字节头；
 *   ③ 空地址项（Null Address）也必须写头且长度=0，不能整项省略——对端按项数
 *      逐项走，少一项即错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2, Chapter 2 第 2-6.1 节（CPF 项结构）、
 *                         第 2-6.2 节（Item Type Code 分配表）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 必须恰为 4 字节
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nTypeId  : INT  ｜ 项类型码 0x0000/0x000C/0x00A1/0x00B2（其余拒收）
// [IN ] nDataLen : DINT ｜ 项数据长度 0..65535
// [IN_OUT] abyBuf: ARRAY[0..3] OF BYTE ｜ 输出项头
// [OUT] bBad     : BOOL ｜ 类型码不支持 / 长度越界
// [RET] 成功     : BOOL
// 计算口径 / formula: buf[0..1]=TYPE(LE), buf[2..3]=LEN(LE)
// 调用示例 / usage:
//   bOk := FC_DL_EnipCpfItemHeaderEncode(nTypeId := 16#00B2, nDataLen := 18,
//            abyBuf := aItem, bBad => bB);
// 扫描周期 / scan:  每拼一个 CPF 项调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCpfItemHeaderEncode : BOOL
VAR_INPUT
    nTypeId  : INT;       // 项类型码 / Item type code
    nDataLen : DINT;      // 项数据长度 / Item data length
END_VAR
VAR_IN_OUT
    abyBuf   : ARRAY[0..3] OF BYTE;   // 输出项头 / Output item header
END_VAR
VAR_OUTPUT
    bBad     : BOOL;      // 入参非法 / Bad input
END_VAR
VAR
    dwType   : DWORD;     // 类型无符号化 / Type as DWORD
    dwLen    : DWORD;     // 长度无符号化 / Length as DWORD
END_VAR
VAR CONSTANT
    DL_ITEM_HDR : DINT := 4;        // 项头长度 / Item header size
    DL_LEN_MAX  : DINT := 65535;    // 项数据上限 / Max item data
END_VAR

FC_DL_EnipCpfItemHeaderEncode := FALSE;
bBad := FALSE;
abyBuf[0] := 0; abyBuf[1] := 0; abyBuf[2] := 0; abyBuf[3] := 0;

// 段 1｜类型白名单：只放行四类真实用到的项，避免发出对端无法归位的盒子
IF NOT ((nTypeId = 16#0000) OR (nTypeId = 16#000C)
     OR (nTypeId = 16#00A1) OR (nTypeId = 16#00B2)) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜长度校验：65535 是项头长度字段的物理上限
IF (nDataLen < 0) OR (nDataLen > DL_LEN_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwType := DINT_TO_DWORD(nTypeId);
dwLen  := DINT_TO_DWORD(nDataLen);

// 段 3｜小端铺字节
abyBuf[0] := DWORD_TO_BYTE(dwType);
abyBuf[1] := DWORD_TO_BYTE(SHR(dwType, 8));
abyBuf[2] := DWORD_TO_BYTE(dwLen);
abyBuf[3] := DWORD_TO_BYTE(SHR(dwLen, 8));

FC_DL_EnipCpfItemHeaderEncode := TRUE;
END_FUNCTION
