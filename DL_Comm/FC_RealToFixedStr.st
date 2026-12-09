(*==============================================================================
 * 组件名称 (Component)  : FC_RealToFixedStr
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   浮点数转固定小数位字符串；支持负号，小数位数越界按 2 位。四舍五入后截断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[31]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVal           : REAL                   输入值
//   iDecimals      : INT                    小数位数 0..6
// 计算口径 / formula: FIXED = 乘 10^k 取整后拆整数与小数部分，补前导零
// 调用示例 / usage:
//   rRet := FC_RealToFixedStr(1.0, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RealToFixedStr : STRING[31]
VAR_INPUT
    rVal : REAL;   // 输入值
    iDecimals : INT;   // 小数位数 0..6
END_VAR
VAR
    i : INT;
    iN : INT;
    iM : INT;
    iCnt : DINT;
    diAcc : DINT;
END_VAR
    IF (iDecimals < 0) OR (iDecimals > 6) THEN
        iN := 2;
    ELSE
        iN := iDecimals;
    END_IF;
    iM := 1;
    FOR i := 1 TO iN DO
        iM := iM * 10;
    END_FOR;
    diAcc := REAL_TO_DINT(rVal * INT_TO_REAL(iM));
    IF diAcc < 0 THEN
        FC_RealToFixedStr := '-';
        diAcc := -diAcc;
    ELSE
        FC_RealToFixedStr := '';
    END_IF;
    FC_RealToFixedStr := CONCAT(FC_RealToFixedStr, DINT_TO_STRING(diAcc / INT_TO_DINT(iM)));
    IF iN > 0 THEN
        FC_RealToFixedStr := CONCAT(FC_RealToFixedStr, '.');
        iCnt := diAcc MOD INT_TO_DINT(iM);
        FOR i := 1 TO iN DO
            iCnt := iCnt * 10;
        END_FOR;
        iCnt := iCnt / INT_TO_DINT(iM);
        FOR i := 1 TO iN - LEN(DINT_TO_STRING(iCnt)) DO
            FC_RealToFixedStr := CONCAT(FC_RealToFixedStr, '0');
        END_FOR;
        FC_RealToFixedStr := CONCAT(FC_RealToFixedStr, DINT_TO_STRING(iCnt));
    END_IF;
END_FUNCTION
