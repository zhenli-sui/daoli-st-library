(*==============================================================================
 * 组件名称 (Component)  : FC_StrPadRight
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   右侧补齐字符到指定长度；目标长度不大于原长时原样返回，上限 255 字符。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[255]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[255]            输入字符串
//   iTargetLen     : INT                    目标长度
//   sPadCh         : STRING[1]              填充字符
// 计算口径 / formula: PADRIGHT = 后置填充至目标长度
// 调用示例 / usage:
//   rRet := FC_StrPadRight('abc', 1, 'abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrPadRight : STRING[255]
VAR_INPUT
    sText : STRING[255];   // 输入字符串
    iTargetLen : INT;   // 目标长度
    sPadCh : STRING[1];   // 填充字符
END_VAR
VAR
    i : INT;
END_VAR
    FC_StrPadRight := sText;
    IF iTargetLen > LEN(sText) THEN
        FOR i := 1 TO iTargetLen - LEN(sText) DO
            FC_StrPadRight := CONCAT(FC_StrPadRight, sPadCh);
        END_FOR;
    END_IF;
END_FUNCTION
