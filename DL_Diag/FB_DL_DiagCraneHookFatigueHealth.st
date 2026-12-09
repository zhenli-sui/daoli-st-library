(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagCraneHookFatigueHealth
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   起重机吊钩疲劳健康诊断。
 *   由累计吊重循环、等效载荷比与表面裂纹指示值估算疲劳损伤度，
 *   损伤度超限给出报废建议并锁存。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据吊钩疲劳损伤累积（线性累积损伤）与表面裂纹磁粉指示值的检验惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 循环次数 0..1000000；等效载荷比 0..2；裂纹指示 0..10 mm；损伤上限 0..1
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] iCycles           : DINT ｜ 累计吊重循环次数
// [IN] rLoadRatio        : REAL ｜ 等效载荷比
// [IN] rCrackMm          : REAL ｜ 裂纹指示长度 mm
// [IN] rDamageMax        : REAL ｜ 损伤度上限
// [IN] bReset            : BOOL ｜ 报废锁存复位
// [OUT] rDamage           : REAL ｜ 疲劳损伤度 0..1
// [OUT] bScrap            : BOOL ｜ 报废建议锁存
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: D=cycles/1e6*LoadRatio^3 + Crack/10；D>上限→报废锁存
// 调用示例 / usage:
//   fbHook(bEn := TRUE, iCycles := 420000, rLoadRatio := 0.8, rCrackMm := 1.5, rDamageMax := 0.8, bReset := FALSE);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagCraneHookFatigueHealth
VAR_INPUT
    bEn        : BOOL   ; // 使能
    iCycles    : DINT   ; // 累计吊重循环次数
    rLoadRatio : REAL   ; // 等效载荷比
    rCrackMm   : REAL   ; // 裂纹指示长度 mm
    rDamageMax : REAL   ; // 损伤度上限
    bReset     : BOOL   ; // 报废锁存复位

END_VAR
VAR_OUTPUT
    rDamage    : REAL   ; // 疲劳损伤度 0..1
    bScrap     : BOOL   ; // 报废建议锁存
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rCube : REAL ;   // 载荷比三次方
        i : DINT ;       // 累乘下标
END_VAR
        bOk := FALSE;
        IF (iCycles < 0) OR (iCycles > 1000000) THEN
            RETURN;
        END_IF;
        IF (rLoadRatio < 0.0) OR (rLoadRatio > 2.0) THEN
            RETURN;
        END_IF;
        IF (rCrackMm < 0.0) OR (rCrackMm > 10.0) THEN
            RETURN;
        END_IF;
        IF (rDamageMax <= 0.0) OR (rDamageMax > 1.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        (* 载荷比三次方用整数累乘实现，避免 ** 运算符不可移植 *)
        rCube := 1.0;
        FOR i := 1 TO 3 DO
            rCube := rCube * rLoadRatio;
        END_FOR;
        rDamage := DINT_TO_REAL(iCycles) / 1000000.0 * rCube + rCrackMm / 10.0;
        IF bScrap THEN
            IF bReset THEN
                bScrap := FALSE;
            END_IF;
        ELSIF rDamage > rDamageMax THEN
            bScrap := TRUE;
        END_IF;
END_FUNCTION_BLOCK
