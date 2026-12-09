(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NickelLateriteLeachAcidCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   镍红土矿酸浸酸耗核算。
 *   由矿石量、镍品位、目标浸出率与酸过量系数，算出理论酸耗与实际加酸量，
 *   酸耗超上限提示降低过量系数或改用分段浸出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据红土矿硫酸浸出的酸耗经验：吨矿酸耗 200~500 kg
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 矿石量 0..5000 t/d；镍品位 0..5 %；浸出率 0..100 %；酸过量系数 1..2
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rOreTpd           : REAL ｜ 矿石处理量 t/d
// [IN] rNiPct            : REAL ｜ 镍品位 %
// [IN] rLeachPct         : REAL ｜ 目标浸出率 %
// [IN] rExcess           : REAL ｜ 酸过量系数
// [IN] rAcidPerNi        : REAL ｜ 单位镍酸耗 kg/kg
// [IN] rLimitKgpt        : REAL ｜ 吨矿酸耗上限 kg/t
// [OUT] rAcidTpd          : REAL ｜ 加酸量 t/d
// [OUT] rAcidKgpt         : REAL ｜ 吨矿酸耗 kg/t
// [OUT] bOver             : BOOL ｜ 超上限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Acid=Ore*Ni%*Leach%*AcidPerNi*Excess/1000；Kgpt=Acid*1000/Ore
// 调用示例 / usage:
//   rA := FC_DL_NickelLateriteLeachAcidCalc(3000.0, 1.8, 92.0, 1.3, 12.0, 400.0, rKg, bOver, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_NickelLateriteLeachAcidCalc : REAL
VAR_INPUT
    rOreTpd    : REAL   ; // 矿石处理量 t/d
    rNiPct     : REAL   ; // 镍品位 %
    rLeachPct  : REAL   ; // 目标浸出率 %
    rExcess    : REAL   ; // 酸过量系数
    rAcidPerNi : REAL   ; // 单位镍酸耗 kg/kg
    rLimitKgpt : REAL   ; // 吨矿酸耗上限 kg/t

END_VAR
VAR_OUTPUT
    rAcidTpd   : REAL   ; // 加酸量 t/d
    rAcidKgpt  : REAL   ; // 吨矿酸耗 kg/t
    bOver      : BOOL   ; // 超上限
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rNiTpd : REAL ;  // 浸出镍量 t/d
END_VAR
        rAcidTpd := 0.0;
        rAcidKgpt := 0.0;
        bOver := FALSE;
        bOk := FALSE;
        IF (rOreTpd <= 0.0) OR (rAcidPerNi <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rExcess < 1.0) OR (rExcess > 2.0) THEN
            RETURN;
        END_IF;
        IF (rLeachPct < 0.0) OR (rLeachPct > 100.0) THEN
            RETURN;
        END_IF;
        (* 先算浸出的镍金属量，再乘单位酸耗与过量系数 *)
        rNiTpd := rOreTpd * rNiPct / 100.0 * rLeachPct / 100.0;
        rAcidTpd := rNiTpd * rAcidPerNi * rExcess / 1000.0;
        rAcidKgpt := rAcidTpd * 1000.0 / rOreTpd;
        bOver := rAcidKgpt > rLimitKgpt;
        bOk := TRUE;
        FC_DL_NickelLateriteLeachAcidCalc := rAcidTpd;
END_FUNCTION
