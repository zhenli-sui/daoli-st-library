FUNCTION neg_e037 : REAL
VAR_INPUT
    rA : REAL;                              // 实数输入
END_VAR
VAR_OUTPUT
    rOut : REAL;                            // 实数输出
END_VAR
    rOut := SQRT('abc');                    // 字符串传给 REAL 形参：类型不匹配 → E037
END_FUNCTION
