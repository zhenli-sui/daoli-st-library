(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec60870ApcIFrameDecode
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   IEC 60870-5-104 APCI 控制域解析。
 *   按控制域首字节低两位区分 I/S/U 帧，I 帧还原 15 位发送与接收序号，
 *   S 帧只带接收序号，U 帧无序号。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-104 第 5 章 APCI 控制域格式（I/S/U 三种帧）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 控制域 4 字节 0..255；序号 0..32767
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nC1               : INT ｜ 控制域第1字节
// [IN] nC2               : INT ｜ 控制域第2字节
// [IN] nC3               : INT ｜ 控制域第3字节
// [IN] nC4               : INT ｜ 控制域第4字节
// [OUT] nSendSeq          : INT ｜ 发送序号（仅 I 帧）
// [OUT] nRecvSeq          : INT ｜ 接收序号
// [OUT] bValid            : BOOL ｜ 控制域自洽
// 计算口径 / formula: I: b0=0, Ns=(c2*256+c1)/2, Nr=(c4*256+c3)/2；S: b0=1 Nr同；U: b0=3
// 调用示例 / usage:
//   nType := FC_DL_Iec60870ApcIFrameDecode(nC1, nC2, nC3, nC4, nNs, nNr, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec60870ApcIFrameDecode : INT
VAR_INPUT
        nC1 : INT ;  // 控制域字节1
        nC2 : INT ;  // 控制域字节2
        nC3 : INT ;  // 控制域字节3
        nC4 : INT ;  // 控制域字节4

END_VAR
VAR_OUTPUT
        nSendSeq : INT  ;  // 发送序号
        nRecvSeq : INT  ;  // 接收序号
        bValid   : BOOL ;  // 控制域自洽

END_VAR
VAR
        nLow : INT ;  // 首字节低两位
END_VAR
        nSendSeq := 0;
        nRecvSeq := 0;
        bValid := FALSE;
        IF (nC1 < 0) OR (nC1 > 255) THEN
            FC_DL_Iec60870ApcIFrameDecode := -1;
            RETURN;
        END_IF;
        IF (nC2 < 0) OR (nC2 > 255) OR (nC3 < 0) OR (nC3 > 255) OR (nC4 < 0) OR (nC4 > 255) THEN
            FC_DL_Iec60870ApcIFrameDecode := -1;
            RETURN;
        END_IF;
        (* 首字节最低位为 0 即 I 帧；低两位 01 为 S 帧；11 为 U 帧 *)
        nLow := nC1 MOD 4;
        IF nLow = 0 THEN
            nSendSeq := (nC1 + nC2 * 256) / 2;
            nRecvSeq := (nC3 + nC4 * 256) / 2;
            bValid := TRUE;
        ELSIF nLow = 1 THEN
            (* S 帧：仅确认，第三四字节为接收序号 *)
            IF (nC1 = 1) AND (nC2 = 0) THEN
                nRecvSeq := (nC3 + nC4 * 256) / 2;
                bValid := TRUE;
            END_IF;
        ELSIF nLow = 3 THEN
            (* U 帧：控制域后三字节必须为 0 *)
            IF (nC2 = 0) AND (nC3 = 0) AND (nC4 = 0) THEN
                bValid := TRUE;
            END_IF;
        END_IF;
        FC_DL_Iec60870ApcIFrameDecode := nLow;
END_FUNCTION
