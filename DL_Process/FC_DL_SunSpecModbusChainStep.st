(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusChainStep
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   模型链跳转：SunSpec 每个模型头是 (ID, 长度) 两个字，下一模型 = 当前偏移 + 2 + 长度。
 *   链尾是 ID=0xFFFF。跳错一步会把"长度字"当模型 ID，解析出一堆垃圾点。
 * 溯源 (Origin)         : 道莅自研 · 依据 SunSpec Modbus 规范 第 5 节 Model Header 与链终止约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 长度单位为寄存器数；返回下一模型头偏移
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   nCurOff  当前模型头偏移（相对块起始）
//   anRegs   寄存器块
//   nCount   有效寄存器数
//   nHopLimit 允许最大跳数（防环，常取 32）
// 计算口径 / formula:
//   id = regs[cur]；len = regs[cur+1]
//   next = cur + 2 + len；next 越界或 id=0xFFFF(65535/-1) → 返回 -1（链尾）
//   环检测：next <= cur 视为异常链，返回 -1
// 调用示例 / usage:
//   nNext := FC_DL_SunSpecModbusChainStep(nCurOff := 2, anRegs := aBlk, nCount := 120,
//           nHopLimit := 32, nModelId => nModelId, nModelLen => nLen, bEnd => bEnd);
// 扫描周期 / 按需（每模型一次，随链遍历）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusChainStep : INT
VAR_INPUT
    nCurOff  : INT;                 // 当前偏移
    anRegs   : ARRAY[0..124] OF INT;// 寄存器块
    nCount   : INT;                 // 有效数
    nHopLimit: INT;                 // 跳数上限
END_VAR
VAR_OUTPUT
    nModelId : INT;                 // 模型 ID
    nModelLen: INT;                 // 模型长度
    bEnd     : BOOL;                // TRUE = 链尾
END_VAR
VAR CONSTANT
    DL_2   : INT := 2;
    DL_END : INT := -1;   // 0xFFFF 按有符号承载为 -1
END_VAR
VAR
    nNext : INT;
    nLen  : INT;
    nId   : INT;
END_VAR

// 段 1｜预置
nModelId := 0;
nModelLen := 0;
bEnd := FALSE;
nNext := -1;

// 段 2｜取头（偏移必须在有效范围内）
IF (nCurOff >= 0) AND (nCurOff + 1 < nCount) THEN
    nId := anRegs[nCurOff];
    nLen := anRegs[nCurOff + 1];
    nModelId := nId;
    nModelLen := nLen;
    IF nId = DL_END THEN
        bEnd := TRUE;
    ELSIF (nLen < 0) OR (nLen > 124) THEN
        bEnd := TRUE;
    ELSE
        nNext := nCurOff + DL_2 + nLen;
        IF nNext + 1 >= nCount THEN
            bEnd := TRUE;
            nNext := -1;
        ELSIF nNext <= nCurOff THEN
            bEnd := TRUE;
            nNext := -1;
        END_IF;
    END_IF;
END_IF;

FC_DL_SunSpecModbusChainStep := nNext;
END_FUNCTION
