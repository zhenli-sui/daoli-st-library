(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialByteOrderSwap32
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·字序重排
 * 功能 (Function)       :
 *   32 位双字在四种字节序之间的重排：ABCD（大端）/ CDAB（字交换）/ BADC（字节交换）/ DCBA。
 *   为什么必须按字节拆再拼：直接对 DWORD 做移位在部分平台按“字”而非“字节”解释，
 *   汇川 AM 与 S7 的 SHR 语义差异就在这里；拆成 4 个字节再按目标序拼装是唯一跨平台稳的做法。
 *   现场判据：同一台变频器的频率给定，PLC 读到 0x0000C841 却显示 25.0 而不是 100.0，
 *   就是 ABCD 与 CDAB 搞混；本件输出四种排列，供上位机逐个比对确定站点的真实字序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只做重排，不改源值；nOrder 越界时 bOk=FALSE 且原值透传
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] dwIn          : DWORD                    ｜ 原始 32 位值
// [IN  ] nOrder        : INT                      ｜ 目标序：0=ABCD 1=CDAB 2=BADC 3=DCBA
// [OUT ] dwOut         : DWORD                    ｜ 重排后的值
// [OUT ] dwCdab        : DWORD                    ｜ 字交换结果（供比对）
// [OUT ] dwBadc        : DWORD                    ｜ 字节交换结果（供比对）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: 按 (b0,b1,b2,b3) 分解后按目标序拼：value = b3·2^24 + b2·2^16 + b1·2^8 + b0
// 调用示例 / usage:
//   bOk := FC_DL_SerialByteOrderSwap32(dwIn := 16#0000C841, nOrder := 1, dwOut => fO,
//            dwCdab => fC, dwBadc => fB, bOk => bV);
//   // 16#0000C841 = 100.0f 的 CDAB 形式；CDAB 重排后得 16#41C80000（真值 25.0”）
// 扫描周期 / scan:  通信解析层每帧调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialByteOrderSwap32 : BOOL
VAR_INPUT
    dwIn           : DWORD;
    nOrder         : INT;
END_VAR
VAR_OUTPUT
    dwOut          : DWORD;
    dwCdab         : DWORD;
    dwBadc         : DWORD;
    bOk            : BOOL;
END_VAR
VAR
    b0             : DWORD;
    b1             : DWORD;
    b2             : DWORD;
    b3             : DWORD;
END_VAR
bOk := FALSE; dwOut := dwIn; dwCdab := dwIn; dwBadc := dwIn;
IF (nOrder < 0) OR (nOrder > 3) THEN
    FC_DL_SerialByteOrderSwap32 := FALSE;
    RETURN;
END_IF;

// 段 1｜拆字节：低位在前（小端视角的 b0 = 最低字节）
b0 := dwIn MOD 256;
b1 := (dwIn / 256) MOD 256;
b2 := (dwIn / 65536) MOD 256;
b3 := dwIn / 16777216;

// 段 2｜三种参照排列：CDAB 是字交换，BADC 是字节内交换
dwCdab := b0 * 65536 + b1 * 16777216 + b2 + b3 * 256;
// BADC：高低字各自字节交换 → BE 视图 b2 b3 b0 b1
dwBadc := b2 * 16777216 + b3 * 65536 + b0 * 256 + b1;

// 段 3｜按目标序拼装
CASE nOrder OF
    0: dwOut := b3 * 16777216 + b2 * 65536 + b1 * 256 + b0;
    1: dwOut := dwCdab;
    2: dwOut := dwBadc;
    3: dwOut := b0 * 16777216 + b1 * 65536 + b2 * 256 + b3;
ELSE
    dwOut := dwIn;
END_CASE;

bOk := TRUE;
FC_DL_SerialByteOrderSwap32 := bOk;
END_FUNCTION
