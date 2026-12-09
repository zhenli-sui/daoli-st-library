(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iso15765FlowControlFrameParse
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   ISO 15765-2 流控帧解析。
 *   由首字节 PCI 类型与后续字节还原流状态、块大小与最小间隔时间，
 *   供多帧传输发送方按对端窗口节流。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15765-2:2016 传输层 PCI 定义（0=单帧 1=首帧 2=连续帧 3=流控帧）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : PCI 类型 0..3；块大小 0..255；间隔时间 0..127；流控状态 0..2
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] byPci             : BYTE ｜ PCI 首字节
// [IN] byByte1           : BYTE ｜ 第二字节
// [IN] byByte2           : BYTE ｜ 第三字节
// [OUT] iPciType          : DINT ｜ PCI 类型
// [OUT] iFlowStatus       : DINT ｜ 流控状态 0=继续 1=等待 2=溢出
// [OUT] iBlockSize        : DINT ｜ 块大小
// [OUT] rSTminMs          : REAL ｜ 最小间隔 ms
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: type=(PCI>>4)；流控帧时 status=byte1，BS=byte1，STmin=byte2
// 调用示例 / usage:
//   bOk := FC_DL_Iso15765FlowControlFrameParse(16#30, 16#00, 16#0A, iT, iS, iBS, rSt, bOk2);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iso15765FlowControlFrameParse : BOOL
VAR_INPUT
    byPci       : BYTE   ; // PCI 首字节
    byByte1     : BYTE   ; // 第二字节
    byByte2     : BYTE   ; // 第三字节

END_VAR
VAR_OUTPUT
    iPciType    : DINT   ; // PCI 类型
    iFlowStatus : DINT   ; // 流控状态 0=继续 1=等待 2=溢出
    iBlockSize  : DINT   ; // 块大小
    rSTminMs    : REAL   ; // 最小间隔 ms
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        iHigh : DINT ;  // PCI 高半字节
END_VAR
        iPciType := 0;
        iFlowStatus := 0;
        iBlockSize := 0;
        rSTminMs := 0.0;
        bOk := FALSE;
        (* 高半字节用除法取整提取，避免移位类型限制 *)
        iHigh := BYTE_TO_DINT(byPci) / 16;
        IF (iHigh < 0) OR (iHigh > 3) THEN
            RETURN;
        END_IF;
        iPciType := iHigh;
        IF iPciType <> 3 THEN
            (* 非流控帧无流控参数，直接判定成功 *)
            bOk := TRUE;
            FC_DL_Iso15765FlowControlFrameParse := TRUE;
            RETURN;
        END_IF;
        iFlowStatus := BYTE_TO_DINT(byByte1);
        IF iFlowStatus > 2 THEN
            RETURN;
        END_IF;
        iBlockSize := BYTE_TO_DINT(byByte2);
        (* STmin 编码：0..127 为毫秒，0xF1..0xF9 为 100..900 us *)
        IF iBlockSize <= 127 THEN
            rSTminMs := DINT_TO_REAL(iBlockSize);
        ELSIF (iBlockSize >= 241) AND (iBlockSize <= 249) THEN
            rSTminMs := DINT_TO_REAL(iBlockSize - 240) / 10.0;
        ELSE
            rSTminMs := 127.0;
        END_IF;
        bOk := TRUE;
        FC_DL_Iso15765FlowControlFrameParse := TRUE;
END_FUNCTION
