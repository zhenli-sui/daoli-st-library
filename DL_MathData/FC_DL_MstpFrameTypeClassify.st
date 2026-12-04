(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MstpFrameTypeClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet MS/TP 帧层
 * 功能 (Function)       :
 *   判定 MS/TP 帧类型并核对长度合法性。8 种帧类型里只有 5/6 承载 APDU，
 *   1/2 是建环邀约（长度 4 或 8），3/4 是测试帧。把 4 字节令牌帧按数据帧解析，
 *   会把帧尾 CRC 当成 APDU 首字节，之后所有字段整体错位 2 字节。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 9.9 节
 *                         表 9-2（帧类型编码与合法长度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : bValid=FALSE 表示该帧应直接丢弃，不做猜测性解析
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nType : 帧类型 0..7
//   nLen  : 帧总长（含头与 CRC）
// 计算口径 / formula:
//   令牌/邀约/应答延后 定长 4（邀约为 4 或扩展 8）；
//   测试帧与数据帧 >= 6（头 4 + CRC 2），数据帧实际 >= 8
// 调用示例 / usage:
//   bOk := FC_DL_MstpFrameTypeClassify(nType := 6, nLen := 20,
//           bExpectReply => bExp, bTokenFrame => bTok);
// 扫描周期 / 每帧一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MstpFrameTypeClassify : BOOL
VAR_INPUT
    nType : INT;   // [0..7]
    nLen  : INT;   // 帧总长
END_VAR
VAR_OUTPUT
    bValid       : BOOL;   // 类型与长度自洽
    bExpectReply : BOOL;   // 本帧要求应答
    bTokenFrame  : BOOL;   // 令牌帧
    bCarriesApdu : BOOL;   // 承载 APDU
    nMinLen      : INT;
    nMaxLen      : INT;    // 0 表示不设上限（<=255）
END_VAR

// 段 1｜预置
bValid := FALSE;
bExpectReply := FALSE;
bTokenFrame := FALSE;
bCarriesApdu := FALSE;
nMinLen := 0;
nMaxLen := 0;

// 段 2｜类型分发
CASE nType OF
    0:
        bTokenFrame := TRUE;
        nMinLen := 4; nMaxLen := 4;
    1:
        nMinLen := 4; nMaxLen := 8;      // 邀约（可带扩展地址）
    2:
        nMinLen := 4; nMaxLen := 8;      // 邀约应答
    3:
        nMinLen := 6; nMaxLen := 255;    // 测试请求
    4:
        nMinLen := 6; nMaxLen := 255;    // 测试应答
    5:
        bCarriesApdu := TRUE; bExpectReply := TRUE;
        nMinLen := 8; nMaxLen := 255;
    6:
        bCarriesApdu := TRUE;
        nMinLen := 8; nMaxLen := 255;
    7:
        nMinLen := 4; nMaxLen := 4;      // 应答延后
ELSE
    FC_DL_MstpFrameTypeClassify := FALSE;
    RETURN;
END_CASE;

// 段 3｜长度核对
IF (nLen < nMinLen) OR (nLen > nMaxLen) THEN
    FC_DL_MstpFrameTypeClassify := FALSE;
    RETURN;
END_IF;
bValid := TRUE;
FC_DL_MstpFrameTypeClassify := TRUE;
END_FUNCTION
