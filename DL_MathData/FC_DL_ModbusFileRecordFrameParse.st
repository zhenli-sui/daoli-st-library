(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusFileRecordFrameParse
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         文件记录（0x14/0x15）报文长度与记录解析。0x14/0x15 用来读写「文件号 + 记录号」寻址的
 *                         参数块（配方、标定表、历史段），报文是一个「7 字节/记录」的定长结构：参考类型 1 + 文件号
 *                         2 + 记录号 2 + 记录长度 2。关键是请求与应答的字节数字段含义不同：请求给的是「数据字节数」
 *                         （0x15 时 = 7×N），应答给的是「字节数」（0x14 时 = 1 + 7×N，多一个记录长度字节）。
 *                         把两者当成同一个数算，长度校验就永远差 1，现场表现为「偶发短帧」。本件按功能码分别核算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus Application Protocol V1.1b3 第 6.12/6.13 节 Read/Write File Record（请求与应答的
 *                         byte count 语义差异、参考类型 6 定义）；按功能码分列长度式为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 字节数 0~255，记录数 0~35。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nFuncCode  : INT ｜ 0x14 读文件记录 或 0x15 写文件记录
// [IN   ] nByteCount : INT ｜ 报文中的 byte count 字段
// [IN   ] bIsRequest : BOOL ｜ TRUE 请求帧 / FALSE 应答帧
// [OUT  ] nRecCount  : INT ｜ 记录条数 N
// [OUT  ] nExpBytes  : INT ｜ 该帧应有的 byte count
// [OUT  ] nCalcBytes : INT ｜ 由 byte count 反推的理论帧长（字节）
// [OUT  ] bConsistent : BOOL ｜ 字段与实际是否一致
// [OUT  ] nLevel     : INT ｜ 0 一致 1 偏差 1 字节（常见应答差）2 非法
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   单记录 7 字节：参考类型 1 + 文件号 2 + 记录号 2 + 记录长度 2
//   0x15 请求：byte count = 7 × N
//   0x14 请求：byte count = 7 × N（每记录指定要读的长度）
//   0x14 应答：byte count = 1 + 7 × N（首字节是总应答长度）
//   0x15 应答：byte count = 7 × N（回显）
// 调用示例 / usage:
//   nExp := FC_DL_ModbusFileRecordFrameParse(nFuncCode := 20, nByteCount := 21,
//           bIsRequest := FALSE, nRecCount => nN, nExpBytes => nEb,
//           nCalcBytes => nCb, bConsistent => bCn, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每解析一帧文件记录报文时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusFileRecordFrameParse : INT
VAR_INPUT
    nFuncCode  : INT;    // 功能码 [-] / Function code 0x14 or 0x15
    nByteCount : INT;    // byte count 字段 [-] / Byte count field
    bIsRequest : BOOL;   // 是否请求帧 [-] / Request frame
END_VAR
VAR_OUTPUT
    nRecCount   : INT;    // 记录条数 [-] / Record count
    nExpBytes   : INT;    // 应有字节数 [-] / Expected bytes
    nCalcBytes  : INT;    // 理论帧长 [-] / Calculated bytes
    bConsistent : BOOL;   // 一致 [-] / Consistent
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_REC  : INT := 7;     // 单记录字节 [-] / bytes per record
    DL_MAXN : INT := 35;    // 记录上限 [-] / max records
    DL_F14  : INT := 20;    // 0x14 [-] / read file record
    DL_F15  : INT := 21;    // 0x15 [-] / write file record
END_VAR
VAR
    nRem : INT;   // 除余 [-] / remainder
END_VAR

// 段 1｜预置
FC_DL_ModbusFileRecordFrameParse := 0;
nRecCount := 0;
nExpBytes := 0;
nCalcBytes := 0;
bConsistent := FALSE;
nLevel := 0;
bBad := FALSE;

// 段 2｜域闸
IF (nFuncCode <> DL_F14) AND (nFuncCode <> DL_F15) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (nByteCount < 0) OR (nByteCount > 255) THEN
    bBad := TRUE;    // byte count 只有一个字节
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜按功能码与方向求记录数
IF (nFuncCode = DL_F15) THEN
    // 写：请求与应答都是 7×N
    nRecCount := nByteCount / DL_REC;
    nExpBytes := nRecCount * DL_REC;
ELSIF bIsRequest THEN
    // 读请求：7×N
    nRecCount := nByteCount / DL_REC;
    nExpBytes := nRecCount * DL_REC;
ELSE
    // 读应答：1 + 7×N（首字节为总长）
    nRecCount := (nByteCount - 1) / DL_REC;
    nExpBytes := 1 + nRecCount * DL_REC;
END_IF;

// 段 4｜记录数上限与整除检查
IF nRecCount > DL_MAXN THEN
    nLevel := 2;    // 超规范上限
    bBad := TRUE;
    RETURN;
END_IF;
IF (NOT bIsRequest) AND (nFuncCode = DL_F14) THEN
    IF nByteCount < 1 THEN
        nRem := 1;                              // 读应答至少含 1 字节总长
    ELSE
        nRem := (nByteCount - 1) MOD DL_REC;    // 应答多一个总长度字节
    END_IF;
ELSE
    nRem := nByteCount MOD DL_REC;              // 请求与写应答为 7 的整数倍
END_IF;
IF nRem <> 0 THEN
    nLevel := 1;    // 不整除：长度字段与实际帧长不一致
END_IF;
IF nByteCount < DL_REC THEN
    nLevel := 1;    // 短于一条记录：长度字段自相矛盾
END_IF;

// 段 5｜理论帧长与一致性（PDU：功能码 1 + byte count 1 + 数据）
nCalcBytes := 2 + nExpBytes;
bConsistent := (nExpBytes = nByteCount);

FC_DL_ModbusFileRecordFrameParse := nRecCount;
END_FUNCTION
