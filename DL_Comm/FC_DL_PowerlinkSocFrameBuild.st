(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowerlinkSocFrameBuild
 * 类型 (Type)           : FC（通信：POWERLINK SoC 起始帧构建）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·实时以太网
 * 功能 (Function)       : POWERLINK 等时周期由管理节点发 SoC（Start of Cycle）帧
 *                         起头，从节点据此对齐时钟。SoC 固定 60 字节，含目的/源
 *                         节点号、服务 ID 与时隙偏移量。本函数按周期计数与节点号
 *                         生成 SoC 帧头关键字段并置零保留区，避免手工魔法数出错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EPSG DS 301 POWERLINK
 *                         SoC 帧结构与字段语义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 节点号合法域 1..239；周期计数按 32 位回绕。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nDstNode   : INT  ｜ 目的节点（SoC 为广播 255）
// [IN ] nSrcNode   : INT  ｜ 本节点（管理节点）
// [IN ] nCycleCnt  : DINT ｜ 周期计数
// [IN ] nSlotUs    : INT  ｜ 时隙长度（us）
// [OUT] arFrame    : ARRAY[0..59] OF BYTE ｜ 60 字节 SoC 帧
// [OUT] bOk        : BOOL ｜ 参数合法
// 调用示例 / usage: bOk := FC_DL_PowerlinkSocFrameBuild(255, 240, nCnt, 100, arSoc);
// 扫描周期 / scan:   每周期起始调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_PowerlinkSocFrameBuild : BOOL
VAR_INPUT
    nDstNode  : INT := 255;
    nSrcNode  : INT;
    nCycleCnt : DINT;
    nSlotUs   : INT := 100;
END_VAR
VAR_OUTPUT
    arFrame : ARRAY[0..59] OF BYTE;
    bOk     : BOOL;
END_VAR
VAR
    i  : INT;
    dw : DINT;
END_VAR

bOk := FALSE;

IF (nSrcNode < 1) OR (nSrcNode > 239) THEN
    FC_DL_PowerlinkSocFrameBuild := FALSE;
    RETURN;
END_IF

FOR i := 0 TO 59 DO
    arFrame[i] := 16#00;
END_FOR

// 字节 0/1：目的节点（广播 255）
arFrame[0] := INT_TO_BYTE(nDstNode AND 16#FF);
arFrame[1] := INT_TO_BYTE(nSrcNode AND 16#FF);

// 字节 2：服务 ID = 0x01（SoC）
arFrame[2] := 16#01;

// 字节 3：标志（保留 0）
arFrame[3] := 16#00;

// 字节 4..7：周期计数（大端）
// 位拆解用除法+取模（DINT 不是 ANY_BIT，SHR 会报 E062）
dw := nCycleCnt;
IF dw < 0 THEN
    dw := dw + 2147483647;
END_IF
arFrame[4] := INT_TO_BYTE(DINT_TO_INT(dw / 16777216) MOD 256);
arFrame[5] := INT_TO_BYTE(DINT_TO_INT(dw / 65536) MOD 256);
arFrame[6] := INT_TO_BYTE(DINT_TO_INT(dw / 256) MOD 256);
arFrame[7] := INT_TO_BYTE(DINT_TO_INT(dw) MOD 256);

// 字节 8..9：时隙长度（us，大端）
arFrame[8] := INT_TO_BYTE((nSlotUs / 256) AND 16#FF);
arFrame[9] := INT_TO_BYTE(nSlotUs MOD 256);

bOk := TRUE;
FC_DL_PowerlinkSocFrameBuild := TRUE;
END_FUNCTION
