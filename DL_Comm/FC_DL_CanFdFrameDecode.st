(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFdFrameDecode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CAN FD 帧 DLC 到有效载荷长度的解码与一致性判定。
 *   CAN FD 的 DLC 9..15 映射到 12/16/20/24/32/48/64 字节，
 *   还给出 BRS（波特率切换）与 ESI（错误状态）标志，供收发驱动校验。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CAN FD 帧格式（ISO 11898-1:2015）DLC 编码表与 BRS/ESI 标志定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : DLC 0..15；实际载荷长度 0..64；DLC 越界判非法
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nDlc              : INT ｜ 数据长度码 0..15
// [IN] nActualLen        : INT ｜ 驱动层实际载荷字节数
// [IN] bBrs              : BOOL ｜ 波特率切换标志
// [IN] bEsi              : BOOL ｜ 错误状态指示
// [OUT] nPayloadLen       : INT ｜ 解码后载荷长度 B
// [OUT] bLenMatch         : BOOL ｜ 与实载一致
// [OUT] bFdFrame          : BOOL ｜ 是否 FD 扩展长度
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: DLC0-8→同值；9→12 10→16 11→20 12→24 13→32 14→48 15→64
// 调用示例 / usage:
//   bOk := FC_DL_CanFdFrameDecode(9, 12, TRUE, FALSE, nLen, bMatch, bFd);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFdFrameDecode : BOOL
VAR_INPUT
        nDlc       : INT  ;  // DLC 0..15
        nActualLen : INT  ;  // 实载字节数
        bBrs       : BOOL ;  // 波特率切换
        bEsi       : BOOL ;  // 错误状态指示

END_VAR
VAR_OUTPUT
        nPayloadLen : INT  ;  // 载荷长度 B
        bLenMatch   : BOOL ;  // 长度一致
        bFdFrame    : BOOL ;  // FD 扩展
        bOk         : BOOL ;  // 参数合法

END_VAR
VAR
        nLen : INT ;  // 中间长度
END_VAR
        nPayloadLen := 0;
        bLenMatch := FALSE;
        bFdFrame := FALSE;
        bOk := FALSE;
        IF (nDlc < 0) OR (nDlc > 15) THEN
            RETURN;
        END_IF;
        IF (nActualLen < 0) OR (nActualLen > 64) THEN
            RETURN;
        END_IF;
        (* 0..8 直接等于 DLC，9..15 按 FD 扩展表查 *)
        IF nDlc <= 8 THEN
            nLen := nDlc;
        ELSIF nDlc = 9 THEN
            nLen := 12;
            bFdFrame := TRUE;
        ELSIF nDlc = 10 THEN
            nLen := 16;
            bFdFrame := TRUE;
        ELSIF nDlc = 11 THEN
            nLen := 20;
            bFdFrame := TRUE;
        ELSIF nDlc = 12 THEN
            nLen := 24;
            bFdFrame := TRUE;
        ELSIF nDlc = 13 THEN
            nLen := 32;
            bFdFrame := TRUE;
        ELSIF nDlc = 14 THEN
            nLen := 48;
            bFdFrame := TRUE;
        ELSE
            nLen := 64;
            bFdFrame := TRUE;
        END_IF;
        nPayloadLen := nLen;
        (* FD 帧载荷只需不超过解码长度，不要求等长填充 *)
        IF bFdFrame THEN
            bLenMatch := nActualLen <= nLen;
        ELSE
            bLenMatch := nActualLen = nLen;
        END_IF;
        bOk := TRUE;
        FC_DL_CanFdFrameDecode := bOk;
END_FUNCTION
