FUNCTION neg_e048 : REAL
VAR_INPUT
    rA : REAL;                              // 输入 A
END_VAR
VAR_OUTPUT
    bOk : BOOL;                             // 有效
END_VAR
    neg_e048 := rA * rUndeclared2;          // 故意引用未声明标识符 → E048
    bOk := TRUE;
END_FUNCTION
