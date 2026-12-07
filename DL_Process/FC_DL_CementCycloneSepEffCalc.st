(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementCycloneSepEffCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥（预热器旋风筒）
 * 功能 (Function)       : 旋风筒分离效率与循环负荷核算，附质量平衡闭合校验。
 *                         分离效率用"粗粉回料/入料"口径：入料必然分成回料与出料两支，
 *                         故 η=回料/入料，不能拿 1−出口浓度/入口浓度 去算（那需要风量与
 *                         含尘浓度两套数据，现场往往不同步采样，误差更大）。
 *                         质量平衡偏差本身是重要诊断量：偏差持续为正说明有积料或仪表
 *                         漂移，偏差为负说明有漏风带尘，二者都不能靠调效率掩盖。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《水泥工艺学》预热器旋风筒
 *                         分离效率与循环负荷定义、GB/T 26281 水泥回转窑热平衡测定；
 *                         质量平衡闭合校验为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 各物流 t/h，效率与负荷为 %。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFeedTph   : REAL ｜ 入筒物料量 t/h
// [IN   ] rCoarseTph : REAL ｜ 粗粉回料量 t/h
// [IN   ] rFineTph   : REAL ｜ 细粉出料量 t/h
// [OUT  ] rEffPct    : REAL ｜ 分离效率 %
// [OUT  ] rCircLoad  : REAL ｜ 循环负荷 %（回料/出料）
// [OUT  ] rImbalPct  : REAL ｜ 质量平衡偏差 %（正=有积料或入料虚高）
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 效率偏低 2 效率低或平衡破坏
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 分离效率   : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: η=回料/入料；循环负荷=回料/出料；偏差=(回料+出料−入料)/入料
// 调用示例 / usage:
//   rE := FC_DL_CementCycloneSepEffCalc(rFeedTph := 200.0, rCoarseTph := 180.0,
//           rFineTph := 18.0, rEffPct => rEf, rCircLoad => rCl, rImbalPct => rIm,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（30~60 s；物流量本身来自称重，刷新慢）
// 运行环境 / env:   IEC 61131-3 标准 ST；单级旋风筒口径，多级串联逐级调用取最低者
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementCycloneSepEffCalc : REAL
VAR_INPUT
    rFeedTph   : REAL;   // 入料 [t/h] / Feed [t/h]
    rCoarseTph : REAL;   // 回料 [t/h] / Coarse return [t/h]
    rFineTph   : REAL;   // 出料 [t/h] / Fine output [t/h]
END_VAR
VAR_OUTPUT
    rEffPct   : REAL;   // 分离效率 [%] / Separation efficiency [%]
    rCircLoad : REAL;   // 循环负荷 [%] / Circulating load [%]
    rImbalPct : REAL;   // 平衡偏差 [%] / Mass balance deviation [%]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rTotal  : REAL;   // 回料+出料 [t/h] / Return plus output [t/h]
    rAbsImb : REAL;   // 偏差绝对值 [%] / Absolute imbalance [%]
END_VAR
VAR CONSTANT
    DL_BIG     : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS     : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_EFF_WRN : REAL := 92.0;     // 效率关注 [%] / Efficiency watch
    DL_EFF_MAX : REAL := 85.0;     // 效率下限 [%] / Efficiency floor
    DL_IMB_MAX : REAL := 5.0;      // 平衡偏差上限 [%] / Balance limit
END_VAR

// 段 1｜预置
FC_DL_CementCycloneSepEffCalc := -1.0;
rEffPct := 0.0;
rCircLoad := 0.0;
rImbalPct := 0.0;
nLevel := 0;
bBad := FALSE;
rTotal := 0.0;
rAbsImb := 0.0;

// 段 2｜非有限拦截
IF NOT (rFeedTph > -DL_BIG AND rFeedTph < DL_BIG)
   OR NOT (rCoarseTph > -DL_BIG AND rCoarseTph < DL_BIG)
   OR NOT (rFineTph > -DL_BIG AND rFineTph < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：入料为分母须为正；各流量非负
IF (rFeedTph <= DL_EPS) OR (rCoarseTph < 0.0) OR (rFineTph < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜效率与循环负荷
rEffPct := rCoarseTph / rFeedTph * 100.0;
rTotal := rCoarseTph + rFineTph;
IF rFineTph <= DL_EPS THEN
    rCircLoad := 9999.0;   // 无出料：全部回料，循环负荷发散，按哨兵值上报
ELSE
    rCircLoad := rCoarseTph / rFineTph * 100.0;
END_IF;

// 段 5｜质量平衡闭合：回料+出料应与入料相等
rImbalPct := (rTotal - rFeedTph) / rFeedTph * 100.0;
rAbsImb := rImbalPct;
IF rAbsImb < 0.0 THEN
    rAbsImb := 0.0 - rAbsImb;
END_IF;
IF rAbsImb > DL_IMB_MAX THEN
    nLevel := 2;   // 平衡先坏，效率数值已不可信
ELSIF rEffPct < DL_EFF_MAX THEN
    nLevel := 2;
ELSIF rEffPct < DL_EFF_WRN THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_CementCycloneSepEffCalc := rEffPct;
END_FUNCTION
