(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3LinkCtrlDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 链路层控制字节解码：DIR / PRM / FCB / FCV 四个标志位 + 4 位功能码。
 *   功能码决定本端该怎么回：主站发 CONFIRMED_USER_DATA 必须回确认帧，回不回
 *   由"是否需要确认"这一个判定位决定，散落在业务代码里最容易漏。
 *   FCB/FCV 是防重传的交替位，只在主站发起的确认类帧里有效，收到时不能用于
 *   其他用途——本件把 bFcbValid 单独输出，避免上层误用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 5.2.2 节（控制字节位定义）、表 5-2（功能码）、
 *                         第 5.3 节（确认与重传）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 功能码仅 0..4 为合法值（0 复位、1 测试、2 确认用户数据、3 非确认用户数据、4 请求链路状态），其余置 bInvalid
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   nCtrl 控制字节 [0..255]
// 计算口径 / formula:
//   DIR=b7（1=主站发出）、PRM=b6（1=发起方）、FCB=b5、FCV=b4、FUNC=b3..0
//   需要回确认：FUNC=2；需要回状态：FUNC=0/1/4
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3LinkCtrlDecode(nCtrl := nCtrlByte, bFromMaster => bM,
//           bPrimary => bP, nFunc => nF, bNeedAck => bAck, bInvalid => bInv);
// 扫描周期 / 每收一帧调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3LinkCtrlDecode : BOOL
VAR_INPUT
    nCtrl : INT;
END_VAR
VAR_OUTPUT
    bFromMaster : BOOL;   // DIR=1
    bPrimary    : BOOL;   // PRM=1
    bFcb        : BOOL;
    bFcv        : BOOL;
    bFcbValid   : BOOL;   // 仅 PRM=1 且 FUNC=2 时 FCB 有意义
    nFunc       : INT;    // 0..15
    bNeedAck    : BOOL;   // 必须回确认帧
    bIsReset    : BOOL;   // FUNC=0 复位链路
    bIsStatusReq: BOOL;   // FUNC=4 请求链路状态
    bInvalid    : BOOL;
END_VAR

bFromMaster := FALSE;
bPrimary := FALSE;
bFcb := FALSE;
bFcv := FALSE;
bFcbValid := FALSE;
nFunc := 0;
bNeedAck := FALSE;
bIsReset := FALSE;
bIsStatusReq := FALSE;
bInvalid := TRUE;

IF (nCtrl >= 0) AND (nCtrl <= 255) THEN
    // 段 1｜逐位拆（用整除取位，不依赖位运算符优先级）
    IF (nCtrl / 128) MOD 2 = 1 THEN
        bFromMaster := TRUE;
    END_IF;
    IF (nCtrl / 64) MOD 2 = 1 THEN
        bPrimary := TRUE;
    END_IF;
    IF (nCtrl / 32) MOD 2 = 1 THEN
        bFcb := TRUE;
    END_IF;
    IF (nCtrl / 16) MOD 2 = 1 THEN
        bFcv := TRUE;
    END_IF;
    nFunc := nCtrl MOD 16;

    // 段 2｜语义派生
    IF nFunc <= 4 THEN
        bInvalid := FALSE;
    END_IF;
    bNeedAck := (nFunc = 2);
    bIsReset := (nFunc = 0);
    bIsStatusReq := (nFunc = 4);
    bFcbValid := bPrimary AND (nFunc = 2);
END_IF;

FC_DL_Dnp3LinkCtrlDecode := NOT bInvalid;
END_FUNCTION
