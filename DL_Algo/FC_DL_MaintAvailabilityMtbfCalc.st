(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintAvailabilityMtbfCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   设备可用度与年停机时长核算。
 *   按 MTBF 与 MTTR 算固有可用度，折算年停机小时数，
 *   与可用度目标比较，供维护策略与备机配置决策。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据固有可用度定义 A = MTBF/(MTBF+MTTR) 与年 8760 小时折算
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : MTBF 0.1..200000 h；MTTR 0..1000 h；目标 0..100 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rMtbfH            : REAL ｜ 平均无故障时间 h
// [IN] rMttrH            : REAL ｜ 平均修复时间 h
// [IN] rTargetPct        : REAL ｜ 可用度目标 %
// [OUT] rAvailPct         : REAL ｜ 固有可用度 %
// [OUT] rDownHPerYear     : REAL ｜ 年停机 h
// [OUT] bMeet             : BOOL ｜ 达标
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: A=MTBF/(MTBF+MTTR)*100；年停机=8760*(1-A/100)
// 调用示例 / usage:
//   rA := FC_DL_MaintAvailabilityMtbfCalc(4000.0, 8.0, 99.5, rDown, bMeet);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintAvailabilityMtbfCalc : REAL
VAR_INPUT
        rMtbfH     : REAL ;  // MTBF h
        rMttrH     : REAL ;  // MTTR h
        rTargetPct : REAL ;  // 目标可用度 %

END_VAR
VAR_OUTPUT
        rAvailPct    : REAL ;  // 可用度 %
        rDownHPerYear: REAL ;  // 年停机 h
        bMeet        : BOOL ;  // 达标
        bOk          : BOOL ;  // 参数合法

END_VAR
VAR
        rSum : REAL ;  // MTBF+MTTR
END_VAR
        rAvailPct := 0.0;
        rDownHPerYear := 0.0;
        bMeet := FALSE;
        bOk := FALSE;
        IF (rMtbfH <= 0.0) OR (rMttrH < 0.0) THEN
            RETURN;
        END_IF;
        IF (rTargetPct < 0.0) OR (rTargetPct > 100.0) THEN
            RETURN;
        END_IF;
        rSum := rMtbfH + rMttrH;
        rAvailPct := rMtbfH / rSum * 100.0;
        rDownHPerYear := 8760.0 * (1.0 - rAvailPct / 100.0);
        bMeet := rAvailPct >= rTargetPct;
        bOk := TRUE;
        FC_DL_MaintAvailabilityMtbfCalc := rAvailPct;
END_FUNCTION
