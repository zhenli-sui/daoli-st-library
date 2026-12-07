(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BccBlockCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : BCC（Block Check Character，逐字节异或）校验字计算与比对。
 *                         与 CRC 的分工：BCC 只抗单比特与奇数位抖动、实现成本近乎为零，
 *                         是老式 ASCII 协议（STX/ETX + BCC）与部分称重/喷码设备的唯一
 *                         校验手段。本件同时给出「计算值」与「与帧尾值比对」的判定，
 *                         避免各现场自己写异或时把 STX 算进去/漏算 ETX 导致永远不通过。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASCII 传输块的 BCC 定义
 *                         （块内数据字节逐位异或，不含起止控制符）与 IEC 61131-3
 *                         第 3 版位串语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : nSkipHead / nSkipTail 用于剔除 STX 与 ETX+BCC 等非数据字节；
 *                         nSkipHead+nSkipTail > nLen 时置 bErr 并返回 0；
 *                         bIncludeCtrl=TRUE 时把跳过的头字节也算进去（少数设备如此）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aFrame      : ARRAY[0..511] OF BYTE ｜ 整帧字节（含起止符）
// [IN   ] nLen        : INT ｜ 整帧长度
// [IN   ] nSkipHead   : INT ｜ 头部非数据字节数（如 STX 占 1）
// [IN   ] nSkipTail   : INT ｜ 尾部非数据字节数（如 ETX + BCC 占 2）
// [IN   ] bIncludeCtrl: BOOL ｜ TRUE = 头字节参与异或（兼容少数设备口径）
// [IN   ] byExpect    : BYTE ｜ 帧内携带的校验字；无则给 0 并看 bMatch
// [OUT  ] bMatch      : BOOL ｜ 计算值 == byExpect
// [OUT  ] bErr        : BOOL ｜ 区间非法
// [RET  ] 校验字      : BYTE
// 计算口径 / formula: bcc = XOR(frame[0..nSkipHead-1] 当 bIncludeCtrl) XOR
//   frame[nSkipHead .. nLen-nSkipTail-1]
// 调用示例 / usage: byC := FC_DL_BccBlockCheck(aFrame := aRx, nLen := 12, nSkipHead := 1,
//   nSkipTail := 2, bIncludeCtrl := FALSE, byExpect := aRx[11], bMatch => bOK);
// 扫描周期 / scan:  FUNCTION 无状态；收帧完成后调用一次，建议与 CRC 分支并存按设备切换
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BccBlockCheck : BYTE
VAR_INPUT
    aFrame       : ARRAY[0..511] OF BYTE;
    nLen         : INT;
    nSkipHead    : INT;
    nSkipTail    : INT;
    bIncludeCtrl : BOOL;
    byExpect     : BYTE;
END_VAR
VAR_OUTPUT
    bMatch : BOOL;
    bErr   : BOOL;
END_VAR
VAR
    i     : INT;
    nEnd  : INT;
    byAcc : BYTE;
END_VAR

bMatch := FALSE;
bErr := FALSE;
FC_DL_BccBlockCheck := 16#00;

IF (nLen <= 0) OR (nLen > 512) OR (nSkipHead < 0) OR (nSkipTail < 0) THEN
    bErr := TRUE;
    RETURN;
END_IF;
nEnd := nLen - nSkipTail;
IF (nSkipHead > nEnd) THEN
    bErr := TRUE;
    RETURN;
END_IF;

byAcc := 16#00;
IF bIncludeCtrl THEN
    FOR i := 0 TO nSkipHead - 1 DO
        byAcc := byAcc XOR aFrame[i];
    END_FOR;
END_IF;

FOR i := nSkipHead TO nEnd - 1 DO
    byAcc := byAcc XOR aFrame[i];
END_FOR;

FC_DL_BccBlockCheck := byAcc;
bMatch := (byAcc = byExpect);

END_FUNCTION
