(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpTelegramFrameHeaderCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   PROFIBUS DP 电报头（SD1/SD2/SD3/SC）识别与长度自洽校核。
 *     四种起始符：0x10（SD1 定长数据）、0x68（SD2 变长数据）、0xA2（SD3 变长数据）、0xE5（短确认）。
 *     SD1/SD2 的 LE 计的是"DA+SA+FC+数据"总字节，去掉 3 字节协议头才是数据长度；
 *     SD2 的 LEr 是 LE 的按位取反校验（LE + LEr 恒为 255），长度对不对要两者同时成立。
 *     为什么 SD2 必须校 LEr：现场常见干扰把 LE 翻成另一个合法值，
 *     只校 LE 会收下一个"长度合理但内容错位"的帧，比丢帧更难查。
 *     本件只判电报头，不做 FCS 数据校验与地址合法性判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : SD 为单字节起始符；LE/Ler 为单字节；输出数据字节数与帧类别
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bySd           : BYTE                   ｜ 起始符 SD
// [IN  ] byLe           : BYTE                   ｜ 长度字节 LE
// [IN  ] byLer          : BYTE                   ｜ 长度反码 LEr（SD2 用）
// [OUT ] nKind          : INT                    ｜ 帧类别 1 SD1/2 SD2/3 SD3/4 SC/0 未知
// [OUT ] nDataLen       : INT                    ｜ 数据域字节数
// [OUT ] bHeaderValid   : BOOL                   ｜ 起始符属四种之一
// [OUT ] bLenOk         : BOOL                   ｜ 长度与反码自洽
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: SD1/SD2: data = LE−3 ；SD2 还要 LE+LEr=255 ；SD3: 长度不在头部
// 调用示例 / usage:
//   bV := FC_DL_DpTelegramFrameHeaderCheck(bySd := 16#68, byLe := 16#0C, byLer := 16#F3,
//             nKind => nK, nDataLen => nD, bHeaderValid => bH, bLenOk => bL, bOk => bOk);
//     // SD2，LE+LEr=255 成立，数据 9 字节
// 扫描周期 / scan:  每收一帧电报头时一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpTelegramFrameHeaderCheck : BOOL
VAR_INPUT
    bySd           : BYTE                  ;  // 起始符 SD / Start delimiter
    byLe           : BYTE                  ;  // 长度字节 LE / Length byte
    byLer          : BYTE                  ;  // 长度反码 LEr（SD2 用） / Inverted length byte for SD2
END_VAR
VAR_OUTPUT
    nKind          : INT                   ;  // 帧类别 1 SD1/2 SD2/3 SD3/4 SC/0 未知 / Telegram kind
    nDataLen       : INT                   ;  // 数据域字节数 / Data field bytes
    bHeaderValid   : BOOL                  ;  // 起始符属四种之一 / Start delimiter recognised
    bLenOk         : BOOL                  ;  // 长度与反码自洽 / Length and its complement agree
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_DP_SD1            : BYTE       := 16#10         ;  // SD1 起始符 / SD1 delimiter
    DL_DP_SD2            : BYTE       := 16#68         ;  // SD2 起始符 / SD2 delimiter
    DL_DP_SD3            : BYTE       := 16#A2         ;  // SD3 起始符 / SD3 delimiter
    DL_DP_SC             : BYTE       := 16#E5         ;  // 短确认起始符 / Short acknowledgement
    DL_DP_HDR3           : INT        := 3             ;  // DA/SA/FC 三字节 / Three protocol bytes
    DL_DP_SUM255         : INT        := 255           ;  // 长度与反码之和 / Length plus complement sum
END_VAR

(* 段 0：出口预置 *)
FC_DL_DpTelegramFrameHeaderCheck := FALSE;
bOk := FALSE; bHeaderValid := FALSE; bLenOk := FALSE;
nKind := 0; nDataLen := 0;

(* 段 1：全域闸（起始符先判，未知值直接不受理） *)
IF bySd = DL_DP_SD1 THEN
    nKind := 1; bHeaderValid := TRUE;
ELSIF bySd = DL_DP_SD2 THEN
    nKind := 2; bHeaderValid := TRUE;
ELSIF bySd = DL_DP_SD3 THEN
    nKind := 3; bHeaderValid := TRUE;
ELSIF bySd = DL_DP_SC THEN
    nKind := 4; bHeaderValid := TRUE;
ELSE
    nKind := 0; bHeaderValid := FALSE;                                  // 未知起始符 / Unknown delimiter
    FC_DL_DpTelegramFrameHeaderCheck := FALSE;
    RETURN;
END_IF;

(* 段 2：分类校长度 *)
CASE nKind OF
1:                                                                      // SD1 定长数据 / SD1 fixed length
    bLenOk := (byLe >= 4) AND (byLe <= 249);                            // DA+SA+FC 至少 3 字节 / At least three header bytes
    IF bLenOk THEN
        nDataLen := BYTE_TO_INT(byLe) - DL_DP_HDR3;                     // 数据字节数 / Data bytes
    END_IF;
2:                                                                      // SD2 变长数据 / SD2 variable length
    bLenOk := (BYTE_TO_INT(byLe) + BYTE_TO_INT(byLer)) = DL_DP_SUM255;  // 反码自洽 / Complement check
    IF bLenOk THEN
        nDataLen := BYTE_TO_INT(byLe) - DL_DP_HDR3;                     // 数据字节数 / Data bytes
    END_IF;
3:                                                                      // SD3：长度靠 FCS 定位 / SD3 length by FCS
    bLenOk := FALSE;                                                    // 头部不含长度 / No length in the header
    nDataLen := 0;
4:                                                                      // SC 短确认，无数据 / Short ack
    bLenOk := TRUE;
    nDataLen := 0;
ELSE
    bLenOk := FALSE;
    nDataLen := 0;
END_CASE;

bOk := TRUE;
FC_DL_DpTelegramFrameHeaderCheck := bOk;

END_FUNCTION
