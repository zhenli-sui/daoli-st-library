(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3QualifierRangeLen
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 限定词码 → 范围字段尺寸查询。流式解析对象头时，必须靠限定词算出
 *   "范围字段占几个字节"，才能定位下一个对象头；算错 1 字节，后面整条报文错位，
 *   表现为"对象数量对不上、变体全乱"这种无法定位的现象。
 *   只实现 IEEE 1815 明确列出的 8 个常用码（0x00/0x01/0x02/0x06/0x07/0x08/0x09/
 *   0x17/0x28）。其余码一律返回 bKnown=FALSE，交给上层记帧错误——不猜，猜错比报错
 *   更难查。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.1.2 节 表 4-1（对象限定词码与范围字段）、
 *                         第 4.1.3 节（索引前缀）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : nRangeBytes 含 count 字段本身；nPrefixBytes 是每个对象前的索引宽度，二者必须分别使用
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   nQual 限定词码 [0..255]
// 计算口径 / formula（范围字段字节数 / 索引前缀字节数）:
//   0x00 = 2 (8 位起止)          / 0
//   0x01 = 4 (16 位起止)         / 0
//   0x02 = 8 (32 位起止)         / 0
//   0x06 = 0 (全部对象)          / 0
//   0x07 = 1 (8 位数量)          / 0
//   0x08 = 2 (16 位数量)         / 0
//   0x09 = 4 (32 位数量)         / 0
//   0x17 = 1 (8 位数量)          / 1 (8 位索引)
//   0x28 = 2 (16 位数量)         / 2 (16 位索引)
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3QualifierRangeLen(nQual := nQ, nRangeBytes => nRB,
//           nPrefixBytes => nPB, bKnown => bK, bStartStop => bSS, bAll => bAll);
// 扫描周期 / 每解析一个对象头一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3QualifierRangeLen : BOOL
VAR_INPUT
    nQual : INT;
END_VAR
VAR_OUTPUT
    nRangeBytes : INT;
    nPrefixBytes: INT;
    bStartStop  : BOOL;   // 起止式（范围由 start/stop 界定）
    bAllObjects : BOOL;   // 0x06 全部对象，无范围字段
    bKnown      : BOOL;
END_VAR

nRangeBytes := 0;
nPrefixBytes := 0;
bStartStop := FALSE;
bAllObjects := FALSE;
bKnown := FALSE;

CASE nQual OF
    0:
        nRangeBytes := 2;
        bStartStop := TRUE;
        bKnown := TRUE;
    1:
        nRangeBytes := 4;
        bStartStop := TRUE;
        bKnown := TRUE;
    2:
        nRangeBytes := 8;
        bStartStop := TRUE;
        bKnown := TRUE;
    6:
        nRangeBytes := 0;
        bAllObjects := TRUE;
        bKnown := TRUE;
    7:
        nRangeBytes := 1;
        bKnown := TRUE;
    8:
        nRangeBytes := 2;
        bKnown := TRUE;
    9:
        nRangeBytes := 4;
        bKnown := TRUE;
    23:                       // 0x17
        nRangeBytes := 1;
        nPrefixBytes := 1;
        bKnown := TRUE;
    40:                       // 0x28
        nRangeBytes := 2;
        nPrefixBytes := 2;
        bKnown := TRUE;
ELSE
    // 未列出的码：保持零值并报 bKnown=FALSE，由上层记帧错误
    nRangeBytes := 0;
    nPrefixBytes := 0;
END_CASE;

FC_DL_Dnp3QualifierRangeLen := bKnown;
END_FUNCTION
