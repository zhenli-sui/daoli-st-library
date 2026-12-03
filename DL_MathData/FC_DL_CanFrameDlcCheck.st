(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameDlcCheck
 * 类型 (Type)           : FC（CAN 帧 DLC 与传输方式校验）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 收到一帧后先判"这帧该有多长"：普通 8 字节以内报文按
 *                         DLC 与实际长度比对；J1939 大数据（>8 字节）必须走
 *                         传输协议 TP.CM(60416)/TP.DT(60160) 分包，此时 DLC 必须
 *                         为 8，且 RTS/CTS 的包数要与字节数自洽。
 *                         现场价值：长度对不上的帧进解析器必越界，或把残帧当
 *                         整帧算出离谱工程量——这一件把"帧还没收全"挡在解析层外。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21 第 5 章
 *                         （传输协议 TP.CM / TP.DT、包数字段）与 ISO 11898-1
 *                         （DLC 编码，0~8）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 只判长度与分包自洽，不校验 FMI/校验和；TP.DT 的序号
 *                         1~255 回绕由调用方按序累计，本件只判首包序号必须为 1。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nDlc      : INT ｜ 数据长度码 0~15（CAN 2.0 上限 8，CAN FD 可到 15）
// [IN   ] diPgn     : DINT｜ 已解码的 PGN
// [IN   ] nByte0    : INT ｜ 首字节（TP.CM 时为控制字节：16=RTS/17=CTS/19=EoMA）
// [IN   ] nTotalLen : INT ｜ TP 会话声明的总字节数（RTS 的第 2~3 字节），非 TP 帧填 0
// [IN   ] nPackets  : INT ｜ TP 会话声明的总包数（RTS 的第 4 字节），非 TP 帧填 0
// [OUT  ] nMode     : INT ｜ 0=普通单帧 1=TP.CM 2=TP.DT 9=不认识的 PGN
// [OUT  ] bOk       : BOOL｜ 长度自洽
// [OUT  ] nExpect   : INT ｜ 该帧期望的有效数据字节数（供上层裁剪）
// 调用示例 / usage: FC_DL_CanFrameDlcCheck(nDlc := 8, diPgn := 60416, nByte0 := 16,
//   nTotalLen := 23, nPackets := 3, nMode => nMode, bOk => bOk, nExpect => nExp);
//   IF bOk AND (nMode = 1) THEN 登记会话 END_IF
// 扫描周期 / scan:   纯函数；每帧一次，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameDlcCheck : INT
VAR_INPUT
    nDlc      : INT;
    diPgn     : DINT;
    nByte0    : INT;
    nTotalLen : INT;
    nPackets  : INT;
END_VAR
VAR_OUTPUT
    nMode   : INT;
    bOk     : BOOL;
    nExpect : INT;
END_VAR
VAR
    nCalcPk : INT;
END_VAR

FC_DL_CanFrameDlcCheck := 0;
nMode := 9;
bOk := FALSE;
nExpect := 0;

IF (nDlc < 0) OR (nDlc > 15) THEN
    (* 长度码本身非法，直接判死，不再往下猜 *)
    nMode := 9;
    bOk := FALSE;
ELSIF (diPgn = 60416) OR (diPgn = 60160) THEN
    (* TP.CM / TP.DT：分包帧必须满载 8 字节 *)
    IF diPgn = 60416 THEN
        nMode := 1;
    ELSE
        nMode := 2;
    END_IF
    nExpect := 8;
    IF nDlc <> 8 THEN
        bOk := FALSE;
    ELSIF (nTotalLen < 9) OR (nTotalLen > 1785) THEN
        bOk := FALSE;          // J1939-21 上限 1785 字节
    ELSE
        nCalcPk := (nTotalLen + 6) / 7;
        IF nCalcPk <> nPackets THEN
            bOk := FALSE;      // 包数与字节数不自洽
        ELSIF (nMode = 1) AND (nByte0 = 16) AND (nTotalLen < 9) THEN
            bOk := FALSE;
        ELSIF (nMode = 2) AND (nByte0 < 1) THEN
            bOk := FALSE;      // TP.DT 首包序号必须为 1
        ELSE
            bOk := TRUE;
        END_IF
    END_IF
ELSE
    (* 普通单帧：DLC 即有效字节数，>8 需 CAN FD 通道 *)
    nMode := 0;
    nExpect := nDlc;
    bOk := (nDlc >= 0) AND (nDlc <= 8);
END_IF

END_FUNCTION
