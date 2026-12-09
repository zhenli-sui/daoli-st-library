(*==============================================================================
 * 组件名称 (Component)  : FC_DaysInMonth
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   计算指定年月天数；月份越界返回 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iYear          : INT                    年份
//   iMonth         : INT                    月份 1..12
// 计算口径 / formula: DAYSINMONTH = 31/30/28(29) 按月与闰年判定
// 调用示例 / usage:
//   rRet := FC_DaysInMonth(1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_DaysInMonth : INT
VAR_INPUT
    iYear : INT;   // 年份
    iMonth : INT;   // 月份 1..12
END_VAR
    FC_DaysInMonth := 0;
    IF (iMonth >= 1) AND (iMonth <= 12) THEN
        IF (iMonth = 1) OR (iMonth = 3) OR (iMonth = 5) OR (iMonth = 7)
            OR (iMonth = 8) OR (iMonth = 10) OR (iMonth = 12) THEN
            FC_DaysInMonth := 31;
        ELSIF (iMonth = 4) OR (iMonth = 6) OR (iMonth = 9) OR (iMonth = 11) THEN
            FC_DaysInMonth := 30;
        ELSE
            IF ((iYear MOD 4) = 0) AND (((iYear MOD 100) <> 0) OR ((iYear MOD 400) = 0)) THEN
                FC_DaysInMonth := 29;
            ELSE
                FC_DaysInMonth := 28;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION
