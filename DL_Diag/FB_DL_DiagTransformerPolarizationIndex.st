(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagTransformerPolarizationIndex
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   变压器绕组绝缘极化指数诊断。
 *   由 15 s 与 60 s 绝缘电阻算出吸收比与极化指数，
 *   并按受潮判据给出绝缘状态分级与锁定标志。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 596 吸收比 R60/R15 与极化指数 PI=R600/R60 的判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : R15 0..100000 MΩ；R60 0..100000 MΩ；R600 0..100000 MΩ；PI 下限 1.3..2.0
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rR15Mohm          : REAL ｜ 15 s 绝缘电阻 MΩ
// [IN] rR60Mohm          : REAL ｜ 60 s 绝缘电阻 MΩ
// [IN] rR600Mohm         : REAL ｜ 600 s 绝缘电阻 MΩ
// [IN] rPiMin            : REAL ｜ PI 下限
// [OUT] rAbsorbRatio      : REAL ｜ 吸收比 R60/R15
// [OUT] rPi               : REAL ｜ 极化指数
// [OUT] iGrade            : DINT ｜ 绝缘状态 0=良好 1=注意 2=受潮
// [OUT] bWet              : BOOL ｜ 受潮判定
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: AR=R60/R15；PI=R600/R60；PI<下限 → 受潮
// 调用示例 / usage:
//   fbPi(bEn := TRUE, rR15Mohm := 1200.0, rR60Mohm := 1900.0, rR600Mohm := 3200.0, rPiMin := 1.5);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagTransformerPolarizationIndex
VAR_INPUT
    bEn          : BOOL   ; // 使能
    rR15Mohm     : REAL   ; // 15 s 绝缘电阻 MΩ
    rR60Mohm     : REAL   ; // 60 s 绝缘电阻 MΩ
    rR600Mohm    : REAL   ; // 600 s 绝缘电阻 MΩ
    rPiMin       : REAL   ; // PI 下限

END_VAR
VAR_OUTPUT
    rAbsorbRatio : REAL   ; // 吸收比 R60/R15
    rPi          : REAL   ; // 极化指数
    iGrade       : DINT   ; // 绝缘状态 0=良好 1=注意 2=受潮
    bWet         : BOOL   ; // 受潮判定
    bOk          : BOOL   ; // 参数合法

END_VAR
        bOk := FALSE;
        IF (rR15Mohm <= 0.0) OR (rR60Mohm <= 0.0) OR (rR600Mohm <= 0.0) THEN
            rAbsorbRatio := 0.0;
            rPi := 0.0;
            iGrade := 2;
            bWet := TRUE;
            RETURN;
        END_IF;
        IF (rPiMin < 1.3) OR (rPiMin > 2.0) THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        rAbsorbRatio := rR60Mohm / rR15Mohm;
        rPi := rR600Mohm / rR60Mohm;
        (* 分级：PI 达标且吸收比≥1.3 为良好；仅 PI 达标为注意 *)
        IF (rPi >= rPiMin) AND (rAbsorbRatio >= 1.3) THEN
            iGrade := 0;
            bWet := FALSE;
        ELSIF rPi >= rPiMin THEN
            iGrade := 1;
            bWet := FALSE;
        ELSE
            iGrade := 2;
            bWet := TRUE;
        END_IF;
END_FUNCTION_BLOCK
