(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolyolefinMeltFlowIndexCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   聚烯烃熔体流动指数（MFI）核算。
 *   由规定负荷下挤出质量与计时时长算出 MFI（g/10 min），
 *   并与牌号窗口比较，超窗即判不合格。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 1133 熔体质量流动速率定义：MFR = m·600/t
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 挤出质量 0..50 g；计时 0..600 s；牌号下限 0..100 g/10min；牌号上限 0..100 g/10min
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rMassG            : REAL ｜ 挤出质量 g
// [IN] rTimeSec          : REAL ｜ 计时时长 s
// [IN] rSpecLow          : REAL ｜ 牌号下限 g/10min
// [IN] rSpecHigh         : REAL ｜ 牌号上限 g/10min
// [OUT] rMfi              : REAL ｜ 实测 MFI g/10min
// [OUT] bOutSpec          : BOOL ｜ 超出牌号窗口
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: MFI=m*600/t
// 调用示例 / usage:
//   rMfi := FC_DL_PolyolefinMeltFlowIndexCalc(3.2, 60.0, 2.0, 4.0, rMfiOut, bBad, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PolyolefinMeltFlowIndexCalc : REAL
VAR_INPUT
    rMassG    : REAL   ; // 挤出质量 g
    rTimeSec  : REAL   ; // 计时时长 s
    rSpecLow  : REAL   ; // 牌号下限 g/10min
    rSpecHigh : REAL   ; // 牌号上限 g/10min

END_VAR
VAR_OUTPUT
    rMfi      : REAL   ; // 实测 MFI g/10min
    bOutSpec  : BOOL   ; // 超出牌号窗口
    bOk       : BOOL   ; // 参数合法

END_VAR
        rMfi := 0.0;
        bOutSpec := FALSE;
        bOk := FALSE;
        (* 计时为零无法折算到 10 min 口径 *)
        IF (rTimeSec <= 0.0) OR (rMassG <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rSpecHigh < rSpecLow) THEN
            RETURN;
        END_IF;
        (* 600 = 10 min / 1 s 的折算系数 *)
        rMfi := rMassG * 600.0 / rTimeSec;
        bOutSpec := (rMfi < rSpecLow) OR (rMfi > rSpecHigh);
        bOk := TRUE;
        FC_DL_PolyolefinMeltFlowIndexCalc := rMfi;
END_FUNCTION
