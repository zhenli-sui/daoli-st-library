(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FixedFrameFieldExtract
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 定长报文按「偏移 + 长度」取字段。老设备（电子秤、条码枪、
 *                         部分变频器监视口）发的是无分隔符的定长帧，字段位置写死在
 *                         手册里。直接拿帧缓冲下标取值，一旦通讯丢字节就会越界读到
 *                         上一帧的残留；本件强制做长度校验并把「帧短」「越界」「正常」
 *                         三种情况分开报，避免用过期数据做判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据定长报文（fixed-width record）
 *                         取值惯例与 IEC 61131-3 数组边界规则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 区域须完整落在 nFrameLen 之内，否则 bShort 置位且返回 0；
 *                         nFieldLen = 0 视为合法（取空字段，返回 0）；nOffset < 0 置 bBad。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aFrame    : ARRAY[0..255] OF BYTE ｜ 完整帧缓冲
// [IN   ] nFrameLen : INT ｜ 实际收到的帧长
// [IN   ] nOffset   : INT ｜ 字段起始偏移（含）
// [IN   ] nFieldLen : INT ｜ 字段长度（0..64）
// [IN_OUT] aOut     : ARRAY[0..63] OF BYTE ｜ 取出的字段（不补 0，按返回长度使用）
// [OUT  ] bShort    : BOOL ｜ 帧长不足，区域越界
// [OUT  ] bBad      : BOOL ｜ 参数非法（负偏移或字段超 64）
// [RET  ] 实际拷贝字节数 : INT
// 计算口径 / formula: 合法条件 nOffset ≥ 0 且 nOffset + nFieldLen ≤ nFrameLen
// 调用示例 / usage: n := FC_DL_FixedFrameFieldExtract(aFrame := aRx, nFrameLen := nRx,
//   nOffset := 3, nFieldLen := 6, aOut := aWeight, bShort => bS);
//   IF NOT bS THEN 交给数字解析件处理 aWeight[0..n-1] END_IF
// 扫描周期 / scan:  FUNCTION 无状态；整帧收齐后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FixedFrameFieldExtract : INT
VAR_INPUT
    aFrame    : ARRAY[0..255] OF BYTE;
    nFrameLen : INT;
    nOffset   : INT;
    nFieldLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    bShort : BOOL;
    bBad   : BOOL;
END_VAR
VAR
    i : INT;
END_VAR

FC_DL_FixedFrameFieldExtract := 0;
bShort := FALSE;
bBad := FALSE;

IF (nOffset < 0) OR (nFieldLen < 0) OR (nFieldLen > 64) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (nFrameLen <= 0) OR (nFrameLen > 256) THEN
    bShort := TRUE;
    RETURN;
END_IF;

IF (nOffset + nFieldLen) > nFrameLen THEN
    bShort := TRUE;
    RETURN;
END_IF;

FOR i := 0 TO nFieldLen - 1 DO
    aOut[i] := aFrame[nOffset + i];
END_FOR;

FC_DL_FixedFrameFieldExtract := nFieldLen;

END_FUNCTION
