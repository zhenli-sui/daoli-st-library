(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintProofTestIntervalCalc
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   验证测试（proof test）周期反解。
 *   按 1oo1 结构 PFDavg = λDU·TI/2 反算满足目标 PFD 的最大测试间隔，
 *   并受工艺允许的最长停车检修周期约束。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-6 1oo1 架构 PFDavg 近似式与检修窗口约束
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : λDU 1e-10..1e-3 /h；目标 PFD 1e-6..1e-1；最长间隔 1..87600 h
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rLambdaDU         : REAL ｜ 不可诊断危险失效率 /h
// [IN] rPfdTarget        : REAL ｜ 目标 PFDavg
// [IN] nMaxIntervalH     : INT ｜ 工艺最长间隔 h
// [OUT] nIntervalH        : INT ｜ 建议测试间隔 h
// [OUT] bFeasible         : BOOL ｜ 可行
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: TI=2*PFD/λDU；TI>max 取 max；TI<1 判不可行
// 调用示例 / usage:
//   nTi := FC_DL_MaintProofTestIntervalCalc(1.0E-6, 1.0E-3, 4368, bFeas, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintProofTestIntervalCalc : INT
VAR_INPUT
        rLambdaDU     : REAL ;  // λDU /h
        rPfdTarget    : REAL ;  // 目标 PFDavg
        nMaxIntervalH : INT  ;  // 最长间隔 h

END_VAR
VAR_OUTPUT
        nIntervalH : INT  ;  // 建议间隔 h
        bFeasible  : BOOL ;  // 可行
        bOk        : BOOL ;  // 参数合法

END_VAR
VAR
        rTi : REAL ;  // 反解间隔 h
END_VAR
        nIntervalH := 0;
        bFeasible := FALSE;
        bOk := FALSE;
        IF (rLambdaDU <= 0.0) OR (rLambdaDU > 0.001) THEN
            RETURN;
        END_IF;
        IF (rPfdTarget <= 0.0) OR (rPfdTarget > 0.1) THEN
            RETURN;
        END_IF;
        IF (nMaxIntervalH < 1) OR (nMaxIntervalH > 87600) THEN
            RETURN;
        END_IF;
        (* 1oo1 无诊断时 PFDavg ≈ λDU * TI / 2，反解 TI *)
        rTi := 2.0 * rPfdTarget / rLambdaDU;
        IF rTi > INT_TO_REAL(nMaxIntervalH) THEN
            rTi := INT_TO_REAL(nMaxIntervalH);
        END_IF;
        (* 间隔不足 1 小时在工程上无意义，判不可行 *)
        IF rTi < 1.0 THEN
            bOk := TRUE;
            FC_DL_MaintProofTestIntervalCalc := 0;
            RETURN;
        END_IF;
        nIntervalH := REAL_TO_INT(rTi);
        bFeasible := TRUE;
        bOk := TRUE;
        FC_DL_MaintProofTestIntervalCalc := nIntervalH;
END_FUNCTION
