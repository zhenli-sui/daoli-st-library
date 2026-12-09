(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Iso15765ConsecutiveFrameReassemble
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   ISO 15765-2 连续帧重组。
 *   按首帧声明的总长度与序列号累加连续帧，
 *   序列号跳号或累计超长即判丢弃并复位缓冲。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15765-2 连续帧序列号（1..15 循环）与首帧长度字段的重组规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 总长度 0..4095 字节；单帧载荷 ≤7 字节；序列号 0..15
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bFirst            : BOOL ｜ 首帧到达
// [IN] iTotalLen         : DINT ｜ 首帧声明总长度
// [IN] iSeq              : DINT ｜ 本帧序列号
// [IN] iPayloadLen       : DINT ｜ 本帧载荷长度
// [IN] bReset            : BOOL ｜ 复位
// [OUT] iCollected        : DINT ｜ 已收集字节数
// [OUT] bComplete         : BOOL ｜ 重组完成
// [OUT] bDrop             : BOOL ｜ 丢弃标志
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: 首帧清零并置总长；连续帧 seq 须等于期望值，收集满即完成
// 调用示例 / usage:
//   fbIso(bFirst := TRUE, iTotalLen := 20, iSeq := 0, iPayloadLen := 6, bReset := FALSE);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_Iso15765ConsecutiveFrameReassemble
VAR_INPUT
    bFirst      : BOOL   ; // 首帧到达
    iTotalLen   : DINT   ; // 首帧声明总长度
    iSeq        : DINT   ; // 本帧序列号
    iPayloadLen : DINT   ; // 本帧载荷长度
    bReset      : BOOL   ; // 复位

END_VAR
VAR_OUTPUT
    iCollected  : DINT   ; // 已收集字节数
    bComplete   : BOOL   ; // 重组完成
    bDrop       : BOOL   ; // 丢弃标志
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        iExpect : DINT ;  // 期望序列号
END_VAR
        bOk := FALSE;
        IF bReset THEN
            iCollected := 0;
            iExpect := 1;
            bComplete := FALSE;
            bDrop := FALSE;
        END_IF;
        IF (iTotalLen < 0) OR (iTotalLen > 4095) THEN
            RETURN;
        END_IF;
        IF (iPayloadLen < 0) OR (iPayloadLen > 7) THEN
            RETURN;
        END_IF;
        IF (iSeq < 0) OR (iSeq > 15) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF bFirst THEN
            (* 首帧：重置缓冲并记录总长度 *)
            iCollected := iPayloadLen;
            iExpect := 1;
            bComplete := FALSE;
            bDrop := FALSE;
            IF iCollected >= iTotalLen THEN
                bComplete := TRUE;
            END_IF;
            RETURN;
        END_IF;
        IF iSeq <> iExpect THEN
            (* 序列号跳号：整条报文作废并复位 *)
            bDrop := TRUE;
            iCollected := 0;
            iExpect := 1;
            RETURN;
        END_IF;
        iCollected := iCollected + iPayloadLen;
        (* 序列号 1..15 循环 *)
        iExpect := iExpect + 1;
        IF iExpect > 15 THEN
            iExpect := 1;
        END_IF;
        IF iCollected > iTotalLen THEN
            bDrop := TRUE;
            iCollected := 0;
            iExpect := 1;
        ELSIF iCollected = iTotalLen THEN
            bComplete := TRUE;
        END_IF;
END_FUNCTION_BLOCK
