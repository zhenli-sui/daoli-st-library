(*==============================================================================
 * 组件名称 (Component)  : FC_StrTryParseBool
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   解析布尔文本；支持 TRUE/FALSE/1/0/ON/OFF 的常见大小写变体，其余返回 FALSE。未做全大小写覆盖（S
 *   T 无大小写折叠），需要时先用 FC_StrToUpper 归一。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[15]             输入字符串
//   bOut           : BOOL                   解析结果
// 计算口径 / formula: PARSEBOOL = 枚举常见大小写变体
// 调用示例 / usage:
//   bOk := FC_StrTryParseBool('abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrTryParseBool : BOOL
VAR_INPUT
    sText : STRING[15];   // 输入字符串
END_VAR
VAR_OUTPUT
    bOut : BOOL;   // 解析结果
END_VAR
    bOut := FALSE;
    FC_StrTryParseBool := FALSE;
    IF (sText = 'TRUE') OR (sText = 'true') OR (sText = 'True') OR (sText = '1') OR (sText = 'ON') OR (sText = 'on') THEN
        bOut := TRUE;
        FC_StrTryParseBool := TRUE;
    ELSIF (sText = 'FALSE') OR (sText = 'false') OR (sText = 'False') OR (sText = '0') OR (sText = 'OFF') OR (sText = 'off') THEN
        bOut := FALSE;
        FC_StrTryParseBool := TRUE;
    END_IF;
END_FUNCTION
