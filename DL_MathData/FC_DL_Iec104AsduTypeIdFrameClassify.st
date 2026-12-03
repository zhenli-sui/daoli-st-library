(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104AsduTypeIdFrameClassify
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : ASDU 类型标识分类与结构判定。类型标识决定后续字段布局：是否带时标、
 *                         信息对象是单点/双点/归一化/标度化/短浮点、是否带品质描述词。
 *                         解析时若按固定 3 字节 IOA + 1 字节 SIQ 处理，遇到带时标的类型
 *                         （2/30 等）就会整体错位，故必须先按类型标识确定结构再取字段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-101/104 类型标识分配表
 *                         （1~40 监视、45~51 与 58~64 控制、70 初始化结束、100~107 系统、
 *                         110~113 参数、120~127 文件传输）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数比较。
 * 接口约定 (Contract)   : 类型标识 1~127；输出类别码与结构标志，不做报文解析。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nTypeId   : INT  ｜ 类型标识 1~127
// [OUT  ] nClass    : INT  ｜ 1 监视 2 控制 3 系统 4 参数 5 文件 0 未知
// [OUT  ] nValueKind: INT  ｜ 0 无 1 单点 2 双点 3 归一化 4 标度化 5 短浮点 6 位串 7 计数
// [OUT  ] bTimeTag  : BOOL ｜ 带 CP56Time2a 时标
// [OUT  ] bHasQds   : BOOL ｜ 带品质描述词
// [OUT  ] bValid    : BOOL ｜ 类型标识在标准分配表内
// [OUT  ] bBad      : BOOL ｜ 入参非法
// [RET  ] 类别码    : INT
// 计算口径 / formula: 按标准分段归类；带时标段为 2~21 与 30~40 与 58~64
// 调用示例 / usage:
//   nC := FC_DL_Iec104AsduTypeIdFrameClassify(nTypeId := 30, nClass => nCl,
//   nValueKind => nVk, bTimeTag => bT, bHasQds => bQ, bValid => bV, bBad => bB);
// 扫描周期 / scan:  事件触发（每帧解析前调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；未分配的类型标识置 bValid=FALSE 但不判非法
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104AsduTypeIdFrameClassify : INT
VAR_INPUT
    nTypeId    : INT;    // 类型标识 / Type identification
END_VAR
VAR_OUTPUT
    nClass     : INT;    // 类别 / Class
    nValueKind : INT;    // 值类型 / Value kind
    bTimeTag   : BOOL;   // 带时标 / Time tagged
    bHasQds    : BOOL;   // 带品质 / Has quality descriptor
    bValid     : BOOL;   // 标准内 / Standard defined
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_TID_MAX : INT := 127;   // 类型标识上限 / Type id ceiling
END_VAR

FC_DL_Iec104AsduTypeIdFrameClassify := 0;
nClass := 0;
nValueKind := 0;
bTimeTag := FALSE;
bHasQds := FALSE;
bValid := FALSE;
bBad := FALSE;

IF (nTypeId < 1) OR (nTypeId > DL_TID_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

bValid := TRUE;

// 监视方向过程信息 1~40
IF (nTypeId >= 1) AND (nTypeId <= 40) THEN
    nClass := 1;
    bHasQds := TRUE;
    // 值类型：单点 1/2/30、双点 3/4/31、位串 5/6/32/37、归一化 9/10/33、
//         标度化 11/12/34、短浮点 13/14/35、累计量 15~22 与 36
    IF (nTypeId = 1) OR (nTypeId = 2) OR (nTypeId = 30) THEN
        nValueKind := 1;
    ELSIF (nTypeId = 3) OR (nTypeId = 4) OR (nTypeId = 31) THEN
        nValueKind := 2;
    ELSIF (nTypeId = 5) OR (nTypeId = 6) OR (nTypeId = 32) OR (nTypeId = 37) THEN
        nValueKind := 6;
    ELSIF (nTypeId = 7) OR (nTypeId = 8) OR (nTypeId = 36) THEN
        nValueKind := 7;
    ELSIF (nTypeId = 9) OR (nTypeId = 10) OR (nTypeId = 33) THEN
        nValueKind := 3;
    ELSIF (nTypeId = 11) OR (nTypeId = 12) OR (nTypeId = 34) THEN
        nValueKind := 4;
    ELSIF (nTypeId = 13) OR (nTypeId = 14) OR (nTypeId = 35) THEN
        nValueKind := 5;
    ELSIF (nTypeId >= 15) AND (nTypeId <= 22) THEN
        nValueKind := 7;
    ELSE
        nValueKind := 0;
    END_IF;
    // 偶数类型标识 = 带 CP56Time2a 时标（标准约定：奇数为不带时标版本）
    IF (nTypeId <= 21) AND ((nTypeId MOD 2) = 0) THEN
        bTimeTag := TRUE;
    ELSIF (nTypeId >= 30) AND (nTypeId <= 40) THEN
        bTimeTag := TRUE;
    END_IF;

// 控制方向 45~51 与 58~64
ELSIF (nTypeId >= 45) AND (nTypeId <= 51) THEN
    nClass := 2;
    nValueKind := 0;
    bTimeTag := FALSE;
    bHasQds := FALSE;
ELSIF (nTypeId >= 58) AND (nTypeId <= 64) THEN
    nClass := 2;
    nValueKind := 0;
    bTimeTag := TRUE;
    bHasQds := FALSE;

// 系统命令 70 与 100~107
ELSIF (nTypeId = 70) THEN
    nClass := 3;
    nValueKind := 0;
    bTimeTag := FALSE;
    bHasQds := FALSE;
ELSIF (nTypeId >= 100) AND (nTypeId <= 107) THEN
    nClass := 3;
    nValueKind := 0;
    // 103 时钟同步、107 测试命令带时标
    IF (nTypeId = 103) OR (nTypeId = 107) THEN
        bTimeTag := TRUE;
    END_IF;

// 参数 110~113
ELSIF (nTypeId >= 110) AND (nTypeId <= 113) THEN
    nClass := 4;
    bHasQds := TRUE;
    IF nTypeId = 110 THEN
        nValueKind := 3;
    ELSIF nTypeId = 111 THEN
        nValueKind := 4;
    ELSIF nTypeId = 112 THEN
        nValueKind := 5;
    END_IF;

// 文件传输 120~127
ELSIF (nTypeId >= 120) AND (nTypeId <= 127) THEN
    nClass := 5;
    bHasQds := FALSE;

ELSE
    // 落在保留段：合法但未分配
    nClass := 0;
    bValid := FALSE;
END_IF;

FC_DL_Iec104AsduTypeIdFrameClassify := nClass;
END_FUNCTION
