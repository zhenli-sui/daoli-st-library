(*==============================================================================
 * 组件名称 (Component)  : FC_BcdToInt
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   两字节 BCD 码转 INT；非法 BCD（半字节>9）按原值加权，调用方保证输入合法。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   wBcd           : WORD                   BCD 码（每半字节 0..9）
// 计算口径 / formula: BCD 解码 = 千百十个位加权求和
// 调用示例 / usage:
//   rRet := FC_BcdToInt(16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_BcdToInt : INT
VAR_INPUT
    wBcd : WORD;   // BCD 码（每半字节 0..9）
END_VAR
    FC_BcdToInt := WORD_TO_INT(SHR(wBcd, 12) AND WORD#16#000F) * 1000
        + WORD_TO_INT(SHR(wBcd, 8) AND WORD#16#000F) * 100
        + WORD_TO_INT(SHR(wBcd, 4) AND WORD#16#000F) * 10
        + WORD_TO_INT(wBcd AND WORD#16#000F);
END_FUNCTION
