(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortCntrIso6346Check
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（箱号校验位）
 * 功能 (Function)       :
 *   ISO 6346 集装箱箱号校验：4 位字母（含所有者代码前缀）+ 6 位序号 → 校验位。
 *   闸口/理货靠人工看箱号，错一位就串货；本件给"箱号是否自洽"的机械判定，不做 OCR，只做数学校验，可与识别结果组合使用。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 6346 集装箱识别标记 第 6 节校验位算法 与 GB/T 1836
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 字母取值表 A=10…Z=38（跳过 11/22/33 的倍数），序号 6 位，校验位 = 加权和 mod 11 再 mod 10
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   sOwner   所有者代码（3~4 位字母，本件用其 ASCII 编码数组传入）
//   anSerial 6 位序号数字
//   nCheck   报文的校验位 0~9
// 计算口径 / formula:
//   v(c) = 字母按 A=10,B=12,…（跳过 11、22、33 后的序号）
//   sum  = Σ v_i × 2^i (i 从 0 起，按位左移)
//   check = (sum mod 11) mod 10
// 调用示例 / usage:
//   bOk := FC_DL_PortCntrIso6346Check(anOwnerCode := aOwner, anSerial := aSer,
//           nCheck := 5, nCalc => nCalc);
// 扫描周期 / 按需（每次识别/录入箱号时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortCntrIso6346Check : BOOL
VAR_INPUT
    anOwnerCode : ARRAY[1..4] OF INT;  // 所有者字母 ASCII，0 表示不足 4 位
    anSerial    : ARRAY[1..6] OF INT;  // 序号 0~9
    nCheck      : INT;                 // 报文校验位
END_VAR
VAR_OUTPUT
    nCalc       : INT;   // 计算出的校验位
    bCharBad    : BOOL;  // TRUE = 出现非字母/非数字字符
END_VAR
VAR CONSTANT
    DL_11  : INT := 11;
    DL_10  : INT := 10;
    DL_4   : INT := 4;
    DL_6   : INT := 6;
END_VAR
VAR
    i     : INT;
    nV    : INT;
    nSum  : DINT;
    nP    : DINT;
    nCh   : INT;
END_VAR

// 段 1｜预置
nCalc := 0;
bCharBad := FALSE;
nSum := 0;
nP := 1;

// 段 2｜所有者字母（A=10 起，跳过 11/22/33 的整数倍：直接用 ISO 表）
FOR i := 1 TO 4 DO
    nCh := anOwnerCode[i];
    IF nCh <> 0 THEN
        nV := 0;
        IF (nCh >= 65) AND (nCh <= 90) THEN
            nV := nCh - 55;                       // A=65 → 10
            // ISO 表跳过 11、22、33 三个值
            IF nV >= 11 THEN nV := nV + 1; END_IF;
            IF nV >= 23 THEN nV := nV + 1; END_IF;
            IF nV >= 34 THEN nV := nV + 1; END_IF;
        ELSE
            bCharBad := TRUE;
        END_IF;
        nSum := nSum + nV * nP;
        nP := nP * 2;
    END_IF;
END_FOR;

// 段 3｜6 位序号
FOR i := 1 TO 6 DO
    nCh := anSerial[i];
    IF (nCh < 0) OR (nCh > 9) THEN
        bCharBad := TRUE;
    END_IF;
    nSum := nSum + nCh * nP;
    nP := nP * 2;
END_FOR;

// 段 4｜校验位
nCalc := DINT_TO_INT(nSum MOD DL_11) MOD DL_10;
FC_DL_PortCntrIso6346Check := (nCalc = nCheck) AND (NOT bCharBad);
END_FUNCTION
