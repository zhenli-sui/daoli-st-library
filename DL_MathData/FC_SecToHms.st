(*==============================================================================
 * 组件名称 (Component)  : FC_SecToHms
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   总秒数拆分为时、分、秒；负输入返回 FALSE 且输出全 0。小时数超 INT 上限（约 596 小时）会溢出，调用方注意量
 *   程。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   diTotalSec     : DINT                   总秒数
//   iHours         : INT                    小时
//   iMins          : INT                    分钟
//   iSecs          : INT                    秒
// 计算口径 / formula: h = sec/3600；m = (sec MOD 3600)/60；s = sec MOD 60
// 调用示例 / usage:
//   bOk := FC_SecToHms(1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SecToHms : BOOL
VAR_INPUT
    diTotalSec : DINT;   // 总秒数
END_VAR
VAR_OUTPUT
    iHours : INT;   // 小时
    iMins : INT;   // 分钟
    iSecs : INT;   // 秒
END_VAR
    IF diTotalSec < 0 THEN
        iHours := 0;
        iMins := 0;
        iSecs := 0;
        FC_SecToHms := FALSE;
    ELSE
        iHours := DINT_TO_INT(diTotalSec / 3600);
        iMins := DINT_TO_INT((diTotalSec MOD 3600) / 60);
        iSecs := DINT_TO_INT(diTotalSec MOD 60);
        FC_SecToHms := TRUE;
    END_IF;
END_FUNCTION
