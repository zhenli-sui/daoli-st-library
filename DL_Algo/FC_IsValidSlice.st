(*==============================================================================
 * 组件名称 (Component)  : FC_IsValidSlice
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   数组切片合法性与越界校验；负参数一律判非法。调用方在访问数组前应先过此件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iStart         : INT                    起始下标
//   iLen           : INT                    长度
//   iCap           : INT                    数组容量
// 计算口径 / formula: start>=0 且 len>=0 且 start+len <= cap
// 调用示例 / usage:
//   bOk := FC_IsValidSlice(1, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_IsValidSlice : BOOL
VAR_INPUT
    iStart : INT;   // 起始下标
    iLen : INT;   // 长度
    iCap : INT;   // 数组容量
END_VAR
    IF (iCap < 0) OR (iStart < 0) OR (iLen < 0) THEN
        FC_IsValidSlice := FALSE;
    ELSE
        FC_IsValidSlice := (iStart + iLen) <= iCap;
    END_IF;
END_FUNCTION
