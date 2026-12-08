(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusAsciiLrcFrameChk
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   Modbus ASCII 帧 LRC 校验。
 *   将 6 个十六进制半字节还原为 3 个数据字节，按纵向冗余校验求补，
 *   与接收到的 LRC 字符比较，给出计算值与是否一致。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 串行链路规范 ASCII 传输模式 LRC（字节和取补）算法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 半字节 0..15；LRC 0..255
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nH1               : INT ｜ 半字节1
// [IN] nH2               : INT ｜ 半字节2
// [IN] nH3               : INT ｜ 半字节3
// [IN] nH4               : INT ｜ 半字节4
// [IN] nH5               : INT ｜ 半字节5
// [IN] nH6               : INT ｜ 半字节6
// [IN] nLrcRecv          : INT ｜ 接收的 LRC
// [OUT] bMatch            : BOOL ｜ 校验一致
// 计算口径 / formula: byte=(hi*16+lo)；lrc=(256-(b1+b2+b3) MOD 256) MOD 256
// 调用示例 / usage:
//   nLrc := FC_DL_ModbusAsciiLrcFrameChk(1,2,0,3,0,4,16#F8, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusAsciiLrcFrameChk : INT
VAR_INPUT
        nH1 : INT ;  // 高半字节
        nH2 : INT ;  // 低半字节
        nH3 : INT ;  // 高半字节
        nH4 : INT ;  // 低半字节
        nH5 : INT ;  // 高半字节
        nH6 : INT ;  // 低半字节
        nLrcRecv : INT ;  // 接收 LRC

END_VAR
VAR_OUTPUT
        bMatch : BOOL ;  // 校验一致

END_VAR
VAR
        nB1 : INT ;  // 字节1
        nB2 : INT ;  // 字节2
        nB3 : INT ;  // 字节3
        nSum : INT ;  // 字节和
        nLrc : INT ;  // 计算 LRC
END_VAR
        bMatch := FALSE;
        IF (nH1 < 0) OR (nH1 > 15) OR (nH2 < 0) OR (nH2 > 15) THEN
            FC_DL_ModbusAsciiLrcFrameChk := 0;
            RETURN;
        END_IF;
        IF (nH3 < 0) OR (nH3 > 15) OR (nH4 < 0) OR (nH4 > 15) THEN
            FC_DL_ModbusAsciiLrcFrameChk := 0;
            RETURN;
        END_IF;
        IF (nH5 < 0) OR (nH5 > 15) OR (nH6 < 0) OR (nH6 > 15) THEN
            FC_DL_ModbusAsciiLrcFrameChk := 0;
            RETURN;
        END_IF;
        (* 两个半字节合成一个字节，按 ASCII 高半字节在前 *)
        nB1 := nH1 * 16 + nH2;
        nB2 := nH3 * 16 + nH4;
        nB3 := nH5 * 16 + nH6;
        nSum := nB1 + nB2 + nB3;
        (* LRC 为字节和的二补数 *)
        nLrc := (256 - (nSum MOD 256)) MOD 256;
        bMatch := nLrc = nLrcRecv;
        FC_DL_ModbusAsciiLrcFrameChk := nLrc;
END_FUNCTION
