(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VaranFrameHeaderChk
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   VARAN 总线帧头与长度域一致性检查。
 *   校验帧起始标识、长度域与实收长度、序号连续性，
 *   CRC32 由链路层硬件校验，本件只做上层白名单判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 VARAN 总线帧结构（起始标识、长度域、序号）与上层差错白名单实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 标识 0..255；长度 0..1500；序号 0..32767
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nMagic1           : INT ｜ 帧首字节（应为 16#56）
// [IN] nMagic2           : INT ｜ 次字节（应为 16#41）
// [IN] nLenField         : INT ｜ 长度域声明值
// [IN] nActualLen        : INT ｜ 实收长度
// [IN] nSeq              : INT ｜ 本帧序号
// [IN] nSeqPrev          : INT ｜ 上帧序号
// [OUT] bMagicOk          : BOOL ｜ 起始标识正确
// [OUT] bLenOk            : BOOL ｜ 长度一致
// [OUT] bSeqOk            : BOOL ｜ 序号连续
// [OUT] bFrameOk          : BOOL ｜ 三项全过
// 计算口径 / formula: magic 16#56/16#41；len 相等；seq=(prev+1) MOD 32768
// 调用示例 / usage:
//   bOk := FC_DL_VaranFrameHeaderChk(16#56, 16#41, 64, 64, 101, 100, bM, bL, bS);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VaranFrameHeaderChk : BOOL
VAR_INPUT
        nMagic1    : INT ;  // 首字节
        nMagic2    : INT ;  // 次字节
        nLenField  : INT ;  // 长度域
        nActualLen : INT ;  // 实收长度
        nSeq       : INT ;  // 本帧序号
        nSeqPrev   : INT ;  // 上帧序号

END_VAR
VAR_OUTPUT
        bMagicOk : BOOL ;  // 标识正确
        bLenOk   : BOOL ;  // 长度一致
        bSeqOk   : BOOL ;  // 序号连续
        bFrameOk : BOOL ;  // 全部通过

END_VAR
VAR
        nNext : INT ;  // 期望序号
END_VAR
        bMagicOk := FALSE;
        bLenOk := FALSE;
        bSeqOk := FALSE;
        bFrameOk := FALSE;
        (* 起始标识必须是 V(0x56) A(0x41) *)
        IF (nMagic1 = 16#56) AND (nMagic2 = 16#41) THEN
            bMagicOk := TRUE;
        END_IF;
        IF (nLenField < 0) OR (nLenField > 1500) THEN
            FC_DL_VaranFrameHeaderChk := FALSE;
            RETURN;
        END_IF;
        IF (nActualLen < 0) OR (nActualLen > 1500) THEN
            FC_DL_VaranFrameHeaderChk := FALSE;
            RETURN;
        END_IF;
        (* 长度域与实收长度必须完全相等 *)
        IF nLenField = nActualLen THEN
            bLenOk := TRUE;
        END_IF;
        (* 序号 15 位回绕，期望本帧为上一帧加一 *)
        IF (nSeq >= 0) AND (nSeq <= 32767) AND (nSeqPrev >= 0) AND (nSeqPrev <= 32767) THEN
            nNext := (nSeqPrev + 1) MOD 32768;
            IF nSeq = nNext THEN
                bSeqOk := TRUE;
            END_IF;
        END_IF;
        bFrameOk := bMagicOk AND bLenOk AND bSeqOk;
        FC_DL_VaranFrameHeaderChk := bFrameOk;
END_FUNCTION
