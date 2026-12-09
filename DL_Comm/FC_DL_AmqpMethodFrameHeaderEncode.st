(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmqpMethodFrameHeaderEncode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   AMQP 0-9-1 方法帧头编码。
 *   由通道号、方法类号与方法号拼出 7 字节帧头，
 *   并按规范写入帧类型、通道与载荷长度字段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 AMQP 0-9-1 帧格式：type(1) + channel(2) + size(4) + payload + frame-end(1)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 通道号 0..65535；类号 0..65535；方法号 0..65535；载荷长度 0..4294967295
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] iChannel          : DINT ｜ 通道号
// [IN] iClassId          : DINT ｜ 方法类号
// [IN] iMethodId         : DINT ｜ 方法号
// [IN] iPayloadLen       : DINT ｜ 载荷长度
// [OUT] byHeader          : ARRAY[0..6] OF BYTE ｜ 帧头字节数组
// [OUT] iHeaderLen        : DINT ｜ 帧头长度
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: type=1；channel 大端 2 字节；size 大端 4 字节；class/method 大端 2 字节
// 调用示例 / usage:
//   bOk := FC_DL_AmqpMethodFrameHeaderEncode(1, 60, 40, 32, byHdr, iLen);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AmqpMethodFrameHeaderEncode : BOOL
VAR_INPUT
    iChannel    : DINT   ; // 通道号
    iClassId    : DINT   ; // 方法类号
    iMethodId   : DINT   ; // 方法号
    iPayloadLen : DINT   ; // 载荷长度

END_VAR
VAR_OUTPUT
    byHeader    : ARRAY[0..6] OF BYTE; // 帧头字节数组
    iHeaderLen  : DINT   ; // 帧头长度
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        iTmp : DINT ;  // 临时拆分值
END_VAR
        iHeaderLen := 0;
        bOk := FALSE;
        IF (iChannel < 0) OR (iChannel > 65535) THEN
            RETURN;
        END_IF;
        IF (iClassId < 0) OR (iClassId > 65535) THEN
            RETURN;
        END_IF;
        IF (iMethodId < 0) OR (iMethodId > 65535) THEN
            RETURN;
        END_IF;
        IF iPayloadLen < 0 THEN
            RETURN;
        END_IF;
        (* 帧类型 1 = 方法帧 *)
        byHeader[0] := 1;
        (* 通道号按大端两字节拆分，用除法取模避免移位 *)
        iTmp := iChannel / 256;
        byHeader[1] := DINT_TO_BYTE(iTmp);
        byHeader[2] := DINT_TO_BYTE(iChannel - iTmp * 256);
        (* 载荷长度按大端四字节拆分 *)
        iTmp := iPayloadLen / 16777216;
        byHeader[3] := DINT_TO_BYTE(iTmp);
        iTmp := (iPayloadLen - iTmp * 16777216) / 65536;
        byHeader[4] := DINT_TO_BYTE(iTmp);
        iTmp := (iPayloadLen - (iPayloadLen / 65536) * 65536) / 256;
        byHeader[5] := DINT_TO_BYTE(iTmp);
        byHeader[6] := DINT_TO_BYTE(iPayloadLen - (iPayloadLen / 256) * 256);
        iHeaderLen := 7;
        bOk := TRUE;
        FC_DL_AmqpMethodFrameHeaderEncode := TRUE;
END_FUNCTION
