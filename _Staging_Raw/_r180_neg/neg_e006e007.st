FUNCTION neg_e006 : REAL
VAR_INPUT
    bA : BOOL;                              // 布尔输入
END_VAR
VAR_OUTPUT
    rOut : REAL;                            // 输出
END_VAR
    rOut := 0.0                             // 故意漏分号 → E007
    bA := TRUE OR FALSE || TRUE;            // 故意用 C 风格或 → E007
END_FUNCTION
