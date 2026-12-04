(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MstpFrameHeaderBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet MS/TP 帧层
 * 功能 (Function)       :
 *   组 4 字节 MS/TP 帧头：帧类型 / 目的地址 / 源地址 / 总长度（含头与 2 字节 CRC）。
 *   长度字段是"含 CRC 的总长"而不是数据长，写成数据长会让对端每次少读 6 字节，
 *   表现为"头正确、数据永远缺尾"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 9.9.1 节
 *                         帧头格式与长度字段语义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 帧头输出为 4 个 0..255 的 INT，便于直接下装串口驱动
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nFrameType : 0..7（0 令牌 1 邀约 2 邀约应答 3 测试请求 4 测试应答
//                5 期待应答的数据 6 不期待应答的数据 7 应答延后）
//   nDst : 0..255（255 为广播）
//   nSrc : 0..127（MS/TP 站地址上限 127）
//   nDataLen : 0..249（长度字段 1 字节，总长 = 6 + 数据长，上限 255）
// 计算口径 / formula: 总长 = 4（头） + nDataLen + 2（CRC）
// 调用示例 / usage:
//   bOk := FC_DL_MstpFrameHeaderBuild(nFrameType := 5, nDst := 3, nSrc := 1,
//           nDataLen := 20, nH0 => nH0, nH3 => nLen);
// 扫描周期 / 每帧组包前调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MstpFrameHeaderBuild : BOOL
VAR_INPUT
    nFrameType : INT;   // [0..7]
    nDst       : INT;   // [0..255]
    nSrc       : INT;   // [0..127]
    nDataLen   : INT;   // [0..249]
END_VAR
VAR_OUTPUT
    nH0 : INT;          // 帧类型
    nH1 : INT;          // 目的地址
    nH2 : INT;          // 源地址
    nH3 : INT;          // 总长度（含 CRC）
    nTotalLen : INT;
END_VAR

// 段 1｜预置
nH0 := 0;
nH1 := 0;
nH2 := 0;
nH3 := 0;
nTotalLen := 0;

// 段 2｜守卫（地址与长度上限是硬约束，超限直接拒组帧）
IF (nFrameType < 0) OR (nFrameType > 7) THEN
    FC_DL_MstpFrameHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nDst < 0) OR (nDst > 255) THEN
    FC_DL_MstpFrameHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nSrc < 0) OR (nSrc > 127) THEN
    FC_DL_MstpFrameHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nDataLen < 0) OR (nDataLen > 249) THEN
    FC_DL_MstpFrameHeaderBuild := FALSE;
    RETURN;
END_IF;

// 段 3｜装配
nH0 := nFrameType;
nH1 := nDst;
nH2 := nSrc;
nTotalLen := 6 + nDataLen;
nH3 := nTotalLen;
FC_DL_MstpFrameHeaderBuild := TRUE;
END_FUNCTION
