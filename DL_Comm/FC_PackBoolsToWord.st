(*==============================================================================
 * 组件名称 (Component)  : FC_PackBoolsToWord
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   16 路布尔打包为 WORD；bit0 对应 b0。用于状态字/控制字组帧。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 WORD
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   b0             : BOOL                   第 0 路布尔（bit 0）
//   b1             : BOOL                   第 1 路布尔（bit 1）
//   b2             : BOOL                   第 2 路布尔（bit 2）
//   b3             : BOOL                   第 3 路布尔（bit 3）
//   b4             : BOOL                   第 4 路布尔（bit 4）
//   b5             : BOOL                   第 5 路布尔（bit 5）
//   b6             : BOOL                   第 6 路布尔（bit 6）
//   b7             : BOOL                   第 7 路布尔（bit 7）
//   b8             : BOOL                   第 8 路布尔（bit 8）
//   b9             : BOOL                   第 9 路布尔（bit 9）
//   b10            : BOOL                   第 10 路布尔（bit 10）
//   b11            : BOOL                   第 11 路布尔（bit 11）
//   b12            : BOOL                   第 12 路布尔（bit 12）
//   b13            : BOOL                   第 13 路布尔（bit 13）
//   b14            : BOOL                   第 14 路布尔（bit 14）
//   b15            : BOOL                   第 15 路布尔（bit 15）
// 计算口径 / formula: bit i = b_i；16 路布尔压成一个 WORD
// 调用示例 / usage:
//   WORD := FC_PackBoolsToWord(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PackBoolsToWord : WORD
VAR_INPUT
    b0 : BOOL;   // 第 0 路布尔（bit 0）
    b1 : BOOL;   // 第 1 路布尔（bit 1）
    b2 : BOOL;   // 第 2 路布尔（bit 2）
    b3 : BOOL;   // 第 3 路布尔（bit 3）
    b4 : BOOL;   // 第 4 路布尔（bit 4）
    b5 : BOOL;   // 第 5 路布尔（bit 5）
    b6 : BOOL;   // 第 6 路布尔（bit 6）
    b7 : BOOL;   // 第 7 路布尔（bit 7）
    b8 : BOOL;   // 第 8 路布尔（bit 8）
    b9 : BOOL;   // 第 9 路布尔（bit 9）
    b10 : BOOL;   // 第 10 路布尔（bit 10）
    b11 : BOOL;   // 第 11 路布尔（bit 11）
    b12 : BOOL;   // 第 12 路布尔（bit 12）
    b13 : BOOL;   // 第 13 路布尔（bit 13）
    b14 : BOOL;   // 第 14 路布尔（bit 14）
    b15 : BOOL;   // 第 15 路布尔（bit 15）
END_VAR
VAR
    wOut : WORD;
END_VAR
    wOut := WORD#16#0;
    IF b0 THEN wOut := wOut OR SHL(WORD#16#1, 0); END_IF;
    IF b1 THEN wOut := wOut OR SHL(WORD#16#1, 1); END_IF;
    IF b2 THEN wOut := wOut OR SHL(WORD#16#1, 2); END_IF;
    IF b3 THEN wOut := wOut OR SHL(WORD#16#1, 3); END_IF;
    IF b4 THEN wOut := wOut OR SHL(WORD#16#1, 4); END_IF;
    IF b5 THEN wOut := wOut OR SHL(WORD#16#1, 5); END_IF;
    IF b6 THEN wOut := wOut OR SHL(WORD#16#1, 6); END_IF;
    IF b7 THEN wOut := wOut OR SHL(WORD#16#1, 7); END_IF;
    IF b8 THEN wOut := wOut OR SHL(WORD#16#1, 8); END_IF;
    IF b9 THEN wOut := wOut OR SHL(WORD#16#1, 9); END_IF;
    IF b10 THEN wOut := wOut OR SHL(WORD#16#1, 10); END_IF;
    IF b11 THEN wOut := wOut OR SHL(WORD#16#1, 11); END_IF;
    IF b12 THEN wOut := wOut OR SHL(WORD#16#1, 12); END_IF;
    IF b13 THEN wOut := wOut OR SHL(WORD#16#1, 13); END_IF;
    IF b14 THEN wOut := wOut OR SHL(WORD#16#1, 14); END_IF;
    IF b15 THEN wOut := wOut OR SHL(WORD#16#1, 15); END_IF;
    FC_PackBoolsToWord := wOut;
END_FUNCTION
