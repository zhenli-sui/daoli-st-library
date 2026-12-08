(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCoverageCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   诊断覆盖率（DC）计算与 SIL2 达标判定。
 *   DC = λDD /(λDD+λDU)，用于证明安全功能自诊断能力，
 *   并对 DC < 90 % 的组合给出不满足 SIL2 的结论。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-2 诊断覆盖率定义与 SIL2 典型 DC ≥ 90 % 要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 失效率 0..1000 /h（含 0，但两者不可同时为 0）
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rLambdaDD         : REAL ｜ 可诊断危险失效率 /h
// [IN] rLambdaDU         : REAL ｜ 不可诊断危险失效率 /h
// [OUT] bSil2Ok           : BOOL ｜ 满足 SIL2 诊断覆盖
// 计算口径 / formula: DC=λDD/(λDD+λDU)*100；DC>=90 判 SIL2 可用
// 调用示例 / usage:
//   rDc := FC_DL_DiagCoverageCalc(9.0E-7, 8.0E-8, bSil2);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagCoverageCalc : REAL
VAR_INPUT
        rLambdaDD : REAL ;  // 可诊断危险失效率 /h
        rLambdaDU : REAL ;  // 不可诊断危险失效率 /h

END_VAR
VAR_OUTPUT
        bSil2Ok : BOOL ;  // SIL2 达标

END_VAR
VAR
        rSum : REAL ;  // 危险失效率合计
        rDc  : REAL ;  // 覆盖率 %
END_VAR
        bSil2Ok := FALSE;
        IF (rLambdaDD < 0.0) OR (rLambdaDU < 0.0) THEN
            FC_DL_DiagCoverageCalc := 0.0;
            RETURN;
        END_IF;
        rSum := rLambdaDD + rLambdaDU;
        (* 两者同时为 0 属参数缺失，不能给出覆盖率 *)
        IF rSum <= 0.0 THEN
            FC_DL_DiagCoverageCalc := 0.0;
            RETURN;
        END_IF;
        rDc := rLambdaDD / rSum * 100.0;
        bSil2Ok := rDc >= 90.0;
        FC_DL_DiagCoverageCalc := rDc;
END_FUNCTION
