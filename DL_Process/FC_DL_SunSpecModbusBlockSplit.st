(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusBlockSplit
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   寄存器块读分片：Modbus 单帧功能码 03 最多 125 个寄存器，SunSpec 模型常超过。
 *   分片起点必须按"模型头"对齐，否则跨模型读会把长度字当数据；本件给对齐后的分片表。
 * 溯源 (Origin)         : 道莅自研 · 依据 Modbus 应用协议规范 第 6.3 节（读保持寄存器上限 125）与 SunSpec 模型对齐要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 地址与长度单位为寄存器；输出分片数与每片起始/长度
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nBaseAddr 块起始寄存器地址（含 40000 段）
//   nTotalLen 需要读的总长度
//   nMaxPer   单帧上限（常取 125）
//   nAlign    对齐边界（模型头 2 字对齐，常取 2）
// 计算口径 / formula:
//   片数 = ceil(total / max_per)
//   第 k 片起始 = base + k×len（len 取满足对齐的最大值）
//   末片长度 = total - 已读长度
// 调用示例 / usage:
//   nFrag := FC_DL_SunSpecModbusBlockSplit(nBaseAddr := 40000, nTotalLen := 386,
//           nMaxPer := 125, nAlign := 2, anStart => aStart, anLen => aLen);
// 扫描周期 / 按需（每次轮询前生成分片表）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusBlockSplit : INT
VAR_INPUT
    nBaseAddr : INT;  // 起始地址
    nTotalLen : INT;  // 总长度
    nMaxPer   : INT;  // 单帧上限
    nAlign    : INT;  // 对齐
END_VAR
VAR_OUTPUT
    anStart   : ARRAY[1..8] OF INT;  // 各片起始地址
    anLen     : ARRAY[1..8] OF INT;  // 各片长度
    bTooLong  : BOOL;                // TRUE = 超过 8 片，调用方需改策略
END_VAR
VAR CONSTANT
    DL_8   : INT := 8;
    DL_0   : INT := 0;
    DL_125 : INT := 125;
END_VAR
VAR
    k     : INT;
    nStep : INT;
    nLeft : INT;
    nTake : INT;
    nDone : DINT;
END_VAR

// 段 1｜预置
bTooLong := FALSE;
nDone := 0;
nLeft := nTotalLen;
nStep := nMaxPer;

// 段 2｜单帧上限夹紧与对齐（向下取到对齐边界）
IF nStep > DL_125 THEN
    nStep := DL_125;
END_IF;
IF nAlign > 1 THEN
    nStep := (nStep / nAlign) * nAlign;
END_IF;
IF nStep <= DL_0 THEN
    nStep := 1;
END_IF;

// 段 3｜逐片生成
IF nLeft <= DL_0 THEN
    FC_DL_SunSpecModbusBlockSplit := 0;
ELSE
    FOR k := 1 TO DL_8 DO
        IF nLeft > DL_0 THEN
            nTake := nStep;
            IF nLeft < nStep THEN
                nTake := nLeft;
            END_IF;
            anStart[k] := nBaseAddr + DINT_TO_INT(nDone);
            anLen[k] := nTake;
            nDone := nDone + nTake;
            nLeft := nTotalLen - DINT_TO_INT(nDone);
        END_IF;
    END_FOR;
    IF nLeft > DL_0 THEN
        bTooLong := TRUE;
    END_IF;
    FC_DL_SunSpecModbusBlockSplit := REAL_TO_INT((DINT_TO_REAL(nTotalLen) + DINT_TO_REAL(nStep) - 1.0) / DINT_TO_REAL(nStep));
END_IF;
END_FUNCTION
