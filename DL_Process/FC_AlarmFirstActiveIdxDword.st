(*==============================================================================
 * 组件名称 (Component)  : FC_AlarmFirstActiveIdxDword
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   获取首个激活报警位索引（低位优先）；无激活报警返回 -1。找到即 EXIT，不遍历全字。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   dwFlags        : DWORD                  报警字
// 计算口径 / formula: 从低位起找首个置位；无报警返回 -1
// 调用示例 / usage:
//   INT := FC_AlarmFirstActiveIdxDword(16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AlarmFirstActiveIdxDword : INT
VAR_INPUT
    dwFlags : DWORD;   // 报警字
END_VAR
VAR
    dwV : DWORD;
    i : INT;
END_VAR
    dwV := dwFlags;
    FC_AlarmFirstActiveIdxDword := -1;
    FOR i := 0 TO 31 DO
        IF (dwV AND DWORD#16#1) <> DWORD#16#0 THEN
            FC_AlarmFirstActiveIdxDword := i;
            EXIT;
        END_IF;
        dwV := SHR(dwV, 1);
    END_FOR;
END_FUNCTION
