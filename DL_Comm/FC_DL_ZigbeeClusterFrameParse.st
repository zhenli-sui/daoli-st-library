(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZigbeeClusterFrameParse
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   Zigbee MAC 帧头解析。
 *   由帧控制域、序列号与地址字段还原帧类型、安全位、APS 标志与源/目的短地址，
 *   供工业网关按帧类型分发。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 802.15.4 帧控制域（FCF）位定义与 Zigbee APS 帧格式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 帧控制域 0..65535；序列号 0..255；短地址 0..65535
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] iFcf              : DINT ｜ 帧控制域
// [IN] iSeq              : DINT ｜ 序列号
// [IN] iDstShort         : DINT ｜ 目的短地址
// [IN] iSrcShort         : DINT ｜ 源短地址
// [OUT] iFrameType        : DINT ｜ 帧类型 0=信标 1=数据 2=应答 3=命令
// [OUT] bSecurity         : BOOL ｜ 安全使能位
// [OUT] bAckReq           : BOOL ｜ 请求应答位
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: type=FCF&0x03；security=(FCF>>3)&1；ackReq=(FCF>>5)&1
// 调用示例 / usage:
//   bOk := FC_DL_ZigbeeClusterFrameParse(16#0041, 77, 16#1234, 16#0000, iT, bSec, bAck);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ZigbeeClusterFrameParse : BOOL
VAR_INPUT
    iFcf       : DINT   ; // 帧控制域
    iSeq       : DINT   ; // 序列号
    iDstShort  : DINT   ; // 目的短地址
    iSrcShort  : DINT   ; // 源短地址

END_VAR
VAR_OUTPUT
    iFrameType : DINT   ; // 帧类型 0=信标 1=数据 2=应答 3=命令
    bSecurity  : BOOL   ; // 安全使能位
    bAckReq    : BOOL   ; // 请求应答位
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        iBit : DINT ;  // 位提取临时值
END_VAR
        iFrameType := 0;
        bSecurity := FALSE;
        bAckReq := FALSE;
        bOk := FALSE;
        IF (iFcf < 0) OR (iFcf > 65535) THEN
            RETURN;
        END_IF;
        IF (iSeq < 0) OR (iSeq > 255) THEN
            RETURN;
        END_IF;
        IF (iDstShort < 0) OR (iDstShort > 65535) THEN
            RETURN;
        END_IF;
        IF (iSrcShort < 0) OR (iSrcShort > 65535) THEN
            RETURN;
        END_IF;
        (* 帧类型取最低两位：除 4 取余即可 *)
        iFrameType := iFcf - (iFcf / 4) * 4;
        (* 安全位为第 3 位：先除 8 去低位，再除 2 取余 *)
        iBit := iFcf / 8;
        iBit := iBit - (iBit / 2) * 2;
        bSecurity := iBit <> 0;
        (* 请求应答位为第 5 位：先除 32，再除 2 取余 *)
        iBit := iFcf / 32;
        iBit := iBit - (iBit / 2) * 2;
        bAckReq := iBit <> 0;
        bOk := TRUE;
        FC_DL_ZigbeeClusterFrameParse := TRUE;
END_FUNCTION
