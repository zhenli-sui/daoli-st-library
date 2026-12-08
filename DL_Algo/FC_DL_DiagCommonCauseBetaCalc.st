(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCommonCauseBetaCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   Beta 因子法共因失效（CCF）份额计算。
 *   按通道总失效率与 β 系数折算共因失效失效率，并按通道数分摊，
 *   用于冗余回路 PFD 计算的共因修正项。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-6 附录 D 的 β 因子模型（λCCF = β·λ，按通道分摊）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : β 0..20 %；总失效率 0..1000 /h；通道数 2..4
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rBetaPct          : REAL ｜ β 系数 %
// [IN] rLambdaTot        : REAL ｜ 通道总失效率 /h
// [IN] nChannels         : INT ｜ 冗余通道数 2..4
// [OUT] rLambdaCcf        : REAL ｜ 共因失效率 /h
// [OUT] rSharePerCh       : REAL ｜ 每通道分摊 /h
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: λccf=β/100*λtot；share=λccf/(n-1)
// 调用示例 / usage:
//   bOk := FC_DL_DiagCommonCauseBetaCalc(5.0, 1.0E-6, 2, rCcf, rShare);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagCommonCauseBetaCalc : BOOL
VAR_INPUT
        rBetaPct   : REAL ;  // β %
        rLambdaTot : REAL ;  // 总失效率 /h
        nChannels  : INT  ;  // 通道数

END_VAR
VAR_OUTPUT
        rLambdaCcf  : REAL ;  // 共因失效率 /h
        rSharePerCh : REAL ;  // 每通道分摊 /h
        bOk         : BOOL ;  // 参数合法

END_VAR
VAR
        rBeta : REAL ;  // β 小数
END_VAR
        rLambdaCcf := 0.0;
        rSharePerCh := 0.0;
        bOk := FALSE;
        IF (rBetaPct < 0.0) OR (rBetaPct > 20.0) THEN
            RETURN;
        END_IF;
        IF (rLambdaTot < 0.0) OR (rLambdaTot > 1000.0) THEN
            RETURN;
        END_IF;
        (* 共因只对冗余结构有意义，通道数须 >= 2 *)
        IF (nChannels < 2) OR (nChannels > 4) THEN
            RETURN;
        END_IF;
        rBeta := rBetaPct / 100.0;
        rLambdaCcf := rBeta * rLambdaTot;
        (* 共因项在 n 取 1 的冗余中按 n-1 个通道分摊 *)
        rSharePerCh := rLambdaCcf / INT_TO_REAL(nChannels - 1);
        bOk := TRUE;
        FC_DL_DiagCommonCauseBetaCalc := bOk;
END_FUNCTION
