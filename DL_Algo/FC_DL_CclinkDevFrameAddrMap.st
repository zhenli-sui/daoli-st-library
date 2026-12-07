(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CclinkDevFrameAddrMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   CC-Link 站号与软元件地址（RX/RY/RWr/RWw）的换算。
 *     标准 Ver.1 模式：每站占 16 点远程输入位（RX）、16 点远程输出位（RY），
 *     以及 4 字远程寄存器（RWr 读 / RWw 写）。
 *     故位软元件全局地址 = 站号×16 + 站内位偏移，字软元件 = 站号×4 + 站内字偏移；
 *     位在字内的位置 = 位偏移 MOD 16，字地址 = 站号×2 + 位偏移 DIV 16。
 *     为什么不能直接用手册里的绝对地址：站号重排或增加占用站后绝对地址整体平移，
 *     写死绝对地址的梯形图在扩容时必然错站（表现为"读到隔壁站的数"）。
 *     本件只做地址换算，不做通信。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 站号 0..63（占用 1 站）；位偏移 0..15；字偏移 0..3
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nStation       : INT                    ｜ 站号 0..63
// [IN  ] nKind          : INT                    ｜ 元件类型 1 RX/2 RY/3 RWr/4 RWw
// [IN  ] nOffset        : INT                    ｜ 站内偏移（位 0..15 / 字 0..3）
// [OUT ] nGlobalBit     : INT                    ｜ 位软元件全局地址（字类返回 0）
// [OUT ] nWordAddr      : INT                    ｜ 所在字地址
// [OUT ] nBitInWord     : INT                    ｜ 字内位号 0..15
// [OUT ] nGlobalWord    : INT                    ｜ 字软元件全局地址（位类返回 0）
// [OUT ] bRangeOk       : BOOL                   ｜ 偏移与站号在合法域
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] nOffMax        : INT                    ｜ 偏移上界
// 计算口径 / formula: bit = station×16 + off ；word = station×4 + off ；bitpos = off MOD 16
// 调用示例 / usage:
//   bV := FC_DL_CclinkDevFrameAddrMap(nStation := 3, nKind := 1, nOffset := 9,
//             nGlobalBit => nGB, nWordAddr => nWA, nBitInWord => nBW, nGlobalWord => nGW,
//             bRangeOk => bR, bOk => bOk);
//     // RX：全局位 3×16+9 = 57，字 3×2+0 = 6，字内第 9 位
// 扫描周期 / scan:  组态变更或首次上电建立点表时一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CclinkDevFrameAddrMap : BOOL
VAR_INPUT
    nStation       : INT                   ;  // 站号 0..63 / Station number
    nKind          : INT                   ;  // 元件类型 1 RX/2 RY/3 RWr/4 RWw / Device kind
    nOffset        : INT                   ;  // 站内偏移（位 0..15 / 字 0..3） / Offset inside the station
END_VAR
VAR_OUTPUT
    nGlobalBit     : INT                   ;  // 位软元件全局地址（字类返回 0） / Global bit address
    nWordAddr      : INT                   ;  // 所在字地址 / Word address containing the bit
    nBitInWord     : INT                   ;  // 字内位号 0..15 / Bit position inside the word
    nGlobalWord    : INT                   ;  // 字软元件全局地址（位类返回 0） / Global word address
    bRangeOk       : BOOL                  ;  // 偏移与站号在合法域 / Offset and station within range
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    nOffMax        : INT                   ;  // 偏移上界 / Offset upper bound
END_VAR
VAR CONSTANT
    DL_CL_BITS_PER_ST    : INT        := 16            ;  // 每站位点数 / Bits per station
    DL_CL_WORDS_PER_ST   : INT        := 4             ;  // 每站字数（Ver.1） / Words per station in version one
    DL_CL_STATION_MAX    : INT        := 63            ;  // 站号上限 / Station upper bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_CclinkDevFrameAddrMap := FALSE;
bOk := FALSE; bRangeOk := FALSE;
nGlobalBit := 0; nWordAddr := 0; nBitInWord := 0; nGlobalWord := 0;
nOffMax := 0;

(* 段 1：全域闸 *)
IF (nStation < 0) OR (nStation > DL_CL_STATION_MAX) THEN RETURN; END_IF;   // 站号越界 / Station out of range
IF (nKind < 1) OR (nKind > 4) THEN RETURN; END_IF;                       // 元件类型越界 / Kind out of range
IF nOffset < 0 THEN RETURN; END_IF;                                      // 负偏移 / Negative offset

(* 段 2：按类型定偏移上界 *)
IF (nKind = 1) OR (nKind = 2) THEN
    nOffMax := DL_CL_BITS_PER_ST - 1;                                    // 位类 0..15 / Bit kinds
ELSE
    nOffMax := DL_CL_WORDS_PER_ST - 1;                                   // 字类 0..3 / Word kinds
END_IF;
bRangeOk := nOffset <= nOffMax;                                          // 偏移合法 / Offset legal
IF NOT bRangeOk THEN
    FC_DL_CclinkDevFrameAddrMap := FALSE;                                // 越界不输出可疑地址 / No suspect address emitted
    RETURN;
END_IF;

(* 段 3：地址换算（每站占 2 字位地址空间、4 字寄存器空间） *)
IF (nKind = 1) OR (nKind = 2) THEN
    nGlobalBit := nStation * DL_CL_BITS_PER_ST + nOffset;                // 全局位地址 / Global bit address
    nWordAddr := nStation * 2 + (nOffset / DL_CL_BITS_PER_ST);           // 所在字（每站 2 字位空间）/ Containing word
    nBitInWord := nOffset MOD DL_CL_BITS_PER_ST;                         // 字内位号 / Bit position
    nGlobalWord := 0;                                                    // 位类无字地址 / Not a word device
ELSE
    nGlobalWord := nStation * DL_CL_WORDS_PER_ST + nOffset;              // 全局字地址 / Global word address
    nGlobalBit := 0;                                                     // 字类无位地址 / Not a bit device
    nWordAddr := nGlobalWord;
    nBitInWord := 0;
END_IF;
bOk := TRUE;
FC_DL_CclinkDevFrameAddrMap := bOk;

END_FUNCTION
