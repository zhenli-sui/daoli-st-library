(*==============================================================================
 * 组件名称 (Component)  : FC_FrameVerifyCrc16Modbus
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   校验帧尾 2 字节 Modbus CRC16；帧长含 CRC。长度不足 3 或超 256 返回 FALSE。Modbus R
 *   TU 约定 CRC 低字节在前。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aFrame         : ARRAY[0..255] OF BYTE  完整帧（含末尾 2 字节 CRC）
//   iFrameLen      : INT                    帧总长度（含 CRC）
// 计算口径 / formula: CRC16/MODBUS（0xA001 反射）对前 N-2 字节计算，与帧尾低字节在前比对
// 调用示例 / usage:
//   bOk := FC_FrameVerifyCrc16Modbus(aFrame, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_FrameVerifyCrc16Modbus : BOOL
VAR_INPUT
    iFrameLen : INT;   // 帧总长度（含 CRC）
END_VAR
VAR_IN_OUT
    aFrame : ARRAY[0..255] OF BYTE;   // 完整帧（含末尾 2 字节 CRC）
END_VAR
VAR
    wCrc : WORD;
    i : INT;
    k : INT;
    wLo : BYTE;
    wHi : BYTE;
END_VAR
    IF (iFrameLen < 3) OR (iFrameLen > 256) THEN
        FC_FrameVerifyCrc16Modbus := FALSE;
    ELSE
        wCrc := WORD#16#FFFF;
        FOR i := 0 TO iFrameLen - 3 DO
            wCrc := wCrc XOR BYTE_TO_WORD(aFrame[i]);
            FOR k := 0 TO 7 DO
                IF (wCrc AND WORD#16#1) <> WORD#16#0 THEN
                    wCrc := SHR(wCrc, 1) XOR WORD#16#A001;
                ELSE
                    wCrc := SHR(wCrc, 1);
                END_IF;
            END_FOR;
        END_FOR;
        wLo := WORD_TO_BYTE(wCrc AND WORD#16#FF);
        wHi := WORD_TO_BYTE(SHR(wCrc, 8) AND WORD#16#FF);
        FC_FrameVerifyCrc16Modbus := (aFrame[iFrameLen - 2] = wLo)
                                      AND (aFrame[iFrameLen - 1] = wHi);
    END_IF;
END_FUNCTION
