(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LteMTelemetryFrameEncode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   LTE-M 遥测帧编码。
 *   由设备号、采集时刻与若干测点值拼出定长遥测帧，
 *   帧头带版本与长度，便于平台侧定长解析。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据工业遥测常见的定长二进制帧结构（版本+长度+设备号+时间戳+测点）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 设备号 0..65535；时间戳 0..4294967295；测点数 1..8；测点值 -32768..32767
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] iDeviceId         : DINT ｜ 设备号
// [IN] iTimestamp        : DINT ｜ 采集时刻 s
// [IN] rPoint1           : REAL ｜ 测点 1 工程值
// [IN] rPoint2           : REAL ｜ 测点 2 工程值
// [OUT] byFrame           : ARRAY[0..11] OF BYTE ｜ 遥测帧字节数组
// [OUT] iFrameLen         : DINT ｜ 帧长度
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: 帧=版本(1)+长度(1)+设备号(2)+时间戳(4)+测点1(2)+测点2(2)
// 调用示例 / usage:
//   bOk := FC_DL_LteMTelemetryFrameEncode(1025, 1796778000, 23.5, 101.2, byF, iL);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LteMTelemetryFrameEncode : BOOL
VAR_INPUT
    iDeviceId  : DINT   ; // 设备号
    iTimestamp : DINT   ; // 采集时刻 s
    rPoint1    : REAL   ; // 测点 1 工程值
    rPoint2    : REAL   ; // 测点 2 工程值

END_VAR
VAR_OUTPUT
    byFrame    : ARRAY[0..11] OF BYTE; // 遥测帧字节数组
    iFrameLen  : DINT   ; // 帧长度
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        iTmp : DINT ;  // 字节拆分临时值
        iV : DINT ;    // 测点整型值
END_VAR
        iFrameLen := 0;
        bOk := FALSE;
        IF (iDeviceId < 0) OR (iDeviceId > 65535) THEN
            RETURN;
        END_IF;
        IF iTimestamp < 0 THEN
            RETURN;
        END_IF;
        (* 版本号与帧长度固定 *)
        byFrame[0] := 1;
        byFrame[1] := 12;
        (* 设备号大端两字节 *)
        iTmp := iDeviceId / 256;
        byFrame[2] := DINT_TO_BYTE(iTmp);
        byFrame[3] := DINT_TO_BYTE(iDeviceId - iTmp * 256);
        (* 时间戳大端四字节 *)
        iTmp := iTimestamp / 16777216;
        byFrame[4] := DINT_TO_BYTE(iTmp);
        iTmp := (iTimestamp - iTmp * 16777216) / 65536;
        byFrame[5] := DINT_TO_BYTE(iTmp);
        iTmp := (iTimestamp - (iTimestamp / 65536) * 65536) / 256;
        byFrame[6] := DINT_TO_BYTE(iTmp);
        byFrame[7] := DINT_TO_BYTE(iTimestamp - (iTimestamp / 256) * 256);
        (* 测点按 0.1 分辨率转整型后大端两字节，溢出按边界钳位 *)
        iV := REAL_TO_DINT(rPoint1 * 10.0);
        IF iV > 32767 THEN
            iV := 32767;
        ELSIF iV < -32768 THEN
            iV := -32768;
        END_IF;
        IF iV < 0 THEN
            iV := iV + 65536;
        END_IF;
        iTmp := iV / 256;
        byFrame[8] := DINT_TO_BYTE(iTmp);
        byFrame[9] := DINT_TO_BYTE(iV - iTmp * 256);
        iV := REAL_TO_DINT(rPoint2 * 10.0);
        IF iV > 32767 THEN
            iV := 32767;
        ELSIF iV < -32768 THEN
            iV := -32768;
        END_IF;
        IF iV < 0 THEN
            iV := iV + 65536;
        END_IF;
        iTmp := iV / 256;
        byFrame[10] := DINT_TO_BYTE(iTmp);
        byFrame[11] := DINT_TO_BYTE(iV - iTmp * 256);
        iFrameLen := 12;
        bOk := TRUE;
        FC_DL_LteMTelemetryFrameEncode := TRUE;
END_FUNCTION
