(*==============================================================================
 * 组件名称 (Component)  : FC_QueuePushDint
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   定长 FIFO 入队；件内回写写指针与元素数。容量非法或队满返回 FALSE 且不改动队列（满队不入丢弃数据）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   diVal          : DINT                   入队值
//   aBuf           : ARRAY[0..63] OF DINT   环形缓冲
//   iCap           : INT                    容量 1..64
//   iTail          : INT                    写指针（件内更新）
//   iCount         : INT                    当前元素数（件内更新）
// 计算口径 / formula: 满队拒绝；写入后 tail 取模回绕
// 调用示例 / usage:
//   bOk := FC_QueuePushDint(1, aBuf, 1, iTail, iCount);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_QueuePushDint : BOOL
VAR_INPUT
    diVal : DINT;   // 入队值
    iCap : INT;   // 容量 1..64
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..63] OF DINT;   // 环形缓冲
    iTail : INT;   // 写指针（件内更新）
    iCount : INT;   // 当前元素数（件内更新）
END_VAR
    IF (iCap < 1) OR (iCap > 64) OR (iCount >= iCap) THEN
        FC_QueuePushDint := FALSE;
    ELSE
        aBuf[iTail] := diVal;
        iTail := iTail + 1;
        IF iTail >= iCap THEN
            iTail := 0;
        END_IF;
        iCount := iCount + 1;
        FC_QueuePushDint := TRUE;
    END_IF;
END_FUNCTION
