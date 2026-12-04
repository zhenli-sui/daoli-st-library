(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgReflowWindowScore
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   回流焊（reflow）profile 合规评分：按 J-STD-020 的四段窗口给分并定位越界项。
 *   ① 四条判据是并列的硬窗口，不能加权平均成一个"总分合格"就放过：
 *      预热速率超限造成飞溅，TAL 超限造成 IMC 过厚（脆断），峰值超限造成
 *      塑封体分层，降温过快造成热应力裂纹——任何一条越界都必须单独报出；
 *   ② TAL（液相线以上时间）从 217 °C（SAC305）起算，不是从峰值起算；
 *      用峰值附近时间会把它算小 3~5 倍；
 *   ③ 评分仅用于产线看板排序（0~100），合格判定一律以四条硬判据为准，
 *      不允许"评分 85 分所以放行"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IPC/JEDEC J-STD-020E 表 4-1
 *                         （无铅回流窗口：预热 150~200 °C、TAL 60~150 s、
 *                         峰值 245~260 °C、升降温 ≤ 3 °C/s）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 温度 °C，时间 s，速率 °C/s
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rPreheatRate  : REAL ｜ 预热段升温速率 °C/s（窗口 1~3）
// [IN ] rSoakTemp     : REAL ｜ 均温段温度 °C（窗口 150~200）
// [IN ] rTalSec       : REAL ｜ 液相线以上时间 s（窗口 60~150，液相线 217 °C）
// [IN ] rPeakTemp     : REAL ｜ 峰值温度 °C（窗口 245~260）
// [IN ] rCoolRate     : REAL ｜ 降温速率 °C/s（窗口 1~4，取绝对值）
// [OUT] bPreheatOk : BOOL ｜ 预热速率达标
// [OUT] bSoakOk    : BOOL ｜ 均温段达标
// [OUT] bTalOk     : BOOL ｜ TAL 达标
// [OUT] bPeakOk    : BOOL ｜ 峰值达标
// [OUT] bCoolOk    : BOOL ｜ 降温达标
// [OUT] nPassCount : INT   ｜ 通过的判据数 0..5
// [OUT] nScore     : INT   ｜ 看板评分 0..100（不作放行依据）
// [OUT] bAllOk     : BOOL ｜ 五条全过
// [OUT] bBad       : BOOL ｜ 入参非法
// [RET] 可用       : BOOL（非 bBad）
// 计算口径 / formula: score = 20*通过条数；bAllOk = 五条全过
// 调用示例 / usage:
//   bOk := FC_DL_PkgReflowWindowScore(rPreheatRate := 2.1, rSoakTemp := 175.0,
//            rTalSec := 95.0, rPeakTemp := 248.0, rCoolRate := 3.0,
//            bPreheatOk => bP1, bSoakOk => bP2, bTalOk => bP3, bPeakOk => bP4,
//            bCoolOk => bP5, nPassCount => nN, nScore => nS, bAllOk => bA, bBad => bB);
// 扫描周期 / scan:  每片/每批回流后由温度曲线采集触发一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgReflowWindowScore : BOOL
VAR_INPUT
    rPreheatRate : REAL;   // 预热速率 / Preheat rate
    rSoakTemp    : REAL;   // 均温温度 / Soak temperature
    rTalSec      : REAL;   // TAL / Time above liquidus
    rPeakTemp    : REAL;   // 峰值 / Peak temperature
    rCoolRate    : REAL;   // 降温速率 / Cooling rate
END_VAR
VAR_OUTPUT
    bPreheatOk : BOOL;
    bSoakOk    : BOOL;
    bTalOk     : BOOL;
    bPeakOk    : BOOL;
    bCoolOk    : BOOL;
    nPassCount : INT;
    nScore     : INT;
    bAllOk     : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    rCoolAbs : REAL;   // 降温速率绝对值 / Absolute cooling rate
END_VAR
VAR CONSTANT
    DL_PRE_MIN : REAL := 1.0;    // 预热下限 °C/s
    DL_PRE_MAX : REAL := 3.0;    // 预热上限
    DL_SOAK_MIN : REAL := 150.0; // 均温下限 °C
    DL_SOAK_MAX : REAL := 200.0; // 均温上限
    DL_TAL_MIN : REAL := 60.0;   // TAL 下限 s
    DL_TAL_MAX : REAL := 150.0;  // TAL 上限 s
    DL_PEAK_MIN : REAL := 245.0; // 峰值下限 °C
    DL_PEAK_MAX : REAL := 260.0; // 峰值上限
    DL_COOL_MAX : REAL := 4.0;   // 降温上限 °C/s
END_VAR

FC_DL_PkgReflowWindowScore := FALSE;
bPreheatOk := FALSE; bSoakOk := FALSE; bTalOk := FALSE; bPeakOk := FALSE; bCoolOk := FALSE;
nPassCount := 0; nScore := 0; bAllOk := FALSE; bBad := FALSE;

// 段 1｜入参校验：速率与时间不得为负，温度在合理物理区间
IF (rPreheatRate < 0.0) OR (rSoakTemp < 0.0) OR (rSoakTemp > 300.0) OR
   (rTalSec < 0.0) OR (rPeakTemp < 100.0) OR (rPeakTemp > 300.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rCoolAbs := rCoolRate;
IF rCoolAbs < 0.0 THEN
    rCoolAbs := -rCoolAbs;
END_IF;

// 段 2｜五条硬窗口
bPreheatOk := (rPreheatRate >= DL_PRE_MIN) AND (rPreheatRate <= DL_PRE_MAX);
bSoakOk := (rSoakTemp >= DL_SOAK_MIN) AND (rSoakTemp <= DL_SOAK_MAX);
bTalOk := (rTalSec >= DL_TAL_MIN) AND (rTalSec <= DL_TAL_MAX);
bPeakOk := (rPeakTemp >= DL_PEAK_MIN) AND (rPeakTemp <= DL_PEAK_MAX);
bCoolOk := (rCoolAbs > 0.0) AND (rCoolAbs <= DL_COOL_MAX);

// 段 3｜计数与评分
nPassCount := 0;
IF bPreheatOk THEN nPassCount := nPassCount + 1; END_IF;
IF bSoakOk THEN nPassCount := nPassCount + 1; END_IF;
IF bTalOk THEN nPassCount := nPassCount + 1; END_IF;
IF bPeakOk THEN nPassCount := nPassCount + 1; END_IF;
IF bCoolOk THEN nPassCount := nPassCount + 1; END_IF;

nScore := nPassCount * 20;
bAllOk := (nPassCount = 5);

FC_DL_PkgReflowWindowScore := TRUE;
END_FUNCTION
