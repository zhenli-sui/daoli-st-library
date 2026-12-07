(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineSlideStickSlipIndexCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         导轨/工作台低速爬行（stick-slip）风险指数。爬行不是「速度不稳」这么笼统：它的机理是
 *                         静摩擦大于动摩擦，在低速段形成「粘住—弹跳」的极限环，表现为进给速度方波化、工件表面
 *                         出现等间距波纹。判据必须两个条件同时成立——摩擦突降（μs−μk 有量）且速度波动占比够大；
 *                         只有波动而没有摩擦突降，多半是伺服增益不足；只有摩擦突降而没有波动，说明当前速度尚未
 *                         进入爬行区。本件把两因子合成无量纲指数，避免单看一个信号误判为机械故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机床设计手册》进给系统摩擦与低速爬行章、摩擦自激振动（stick-slip）判别条件；
 *                         「摩擦突降 × 速度波动率」双因子合成指数与阈值分层为独立设计，须现场标定。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 速度 mm/s，摩擦系数无量纲，输出指数为百分制无量纲量。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVmeanMmS   : REAL ｜ 该段平均进给速度 mm/s
// [IN   ] rVrippleMmS : REAL ｜ 速度波动标准差 mm/s（同段采样）
// [IN   ] rMuStatic   : REAL ｜ 静摩擦系数
// [IN   ] rMuKinetic  : REAL ｜ 动摩擦系数
// [OUT  ] rRippleRatio: REAL ｜ 速度波动率（标准差/均值）
// [OUT  ] rMuDrop     : REAL ｜ 摩擦突降率（μs−μk）/μk
// [OUT  ] rStickIndex : REAL ｜ 爬行指数 0~100
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 轻微 2 明显爬行
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula:
//   波动率 = σ_v / v̄
//   摩擦突降率 = (μs − μk) / μk（μk 为分母，μk 不得为零）
//   爬行指数 = 100 × 波动率 × 摩擦突降率
//   判级（须现场标定）：> 8 → 2；> 4 → 1；摩擦突降率 ≤ 0 → 恒 0 级（无自激源）
// 调用示例 / usage:
//   rS := FC_DL_MachineSlideStickSlipIndexCalc(rVmeanMmS := 0.8, rVrippleMmS := 0.11,
//           rMuStatic := 0.16, rMuKinetic := 0.13, rRippleRatio => rR,
//           rMuDrop => rMd, rStickIndex => rSi, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每段低速进给结束后统计一次），不参与周期扫描
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineSlideStickSlipIndexCalc : REAL
VAR_INPUT
    rVmeanMmS   : REAL;   // 平均速度 [mm/s] / Mean velocity
    rVrippleMmS : REAL;   // 速度波动 [mm/s] / Velocity ripple std
    rMuStatic   : REAL;   // 静摩擦系数 [-] / Static friction coefficient
    rMuKinetic  : REAL;   // 动摩擦系数 [-] / Kinetic friction coefficient
END_VAR
VAR_OUTPUT
    rRippleRatio : REAL;  // 波动率 [-] / Ripple ratio
    rMuDrop      : REAL;  // 摩擦突降率 [-] / Friction drop ratio
    rStickIndex  : REAL;  // 爬行指数 [-] / Stick-slip index
    nLevel       : INT;   // 等级 / Level
    bBad         : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-9;   // 摩擦系数零闸 [-] / Friction zero gate
    DL_HI    : REAL := 8.0;      // 明显爬行阈值 [-] / Severe threshold
    DL_MID   : REAL := 4.0;      // 轻微爬行阈值 [-] / Mild threshold
    DL_GAIN  : REAL := 100.0;    // 百分制放大 [-] / Percent scaling
END_VAR

// 段 1｜预置
FC_DL_MachineSlideStickSlipIndexCalc := 0.0;
rRippleRatio := 0.0;
rMuDrop := 0.0;
rStickIndex := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rVmeanMmS > -DL_BIG AND rVmeanMmS < DL_BIG)
   OR NOT (rVrippleMmS > -DL_BIG AND rVrippleMmS < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rMuStatic > -DL_BIG AND rMuStatic < DL_BIG)
   OR NOT (rMuKinetic > -DL_BIG AND rMuKinetic < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸（均值须为正；动摩擦系数须为正，否则突降率无定义）
IF (rVmeanMmS <= 0.0) OR (rMuKinetic <= DL_EPS) OR (rVrippleMmS < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜两因子
rRippleRatio := rVrippleMmS / rVmeanMmS;
rMuDrop := (rMuStatic - rMuKinetic) / rMuKinetic;

// 段 5｜无自激源时指数恒零（静摩擦不大于动摩擦，不会粘滑）
IF rMuDrop <= 0.0 THEN
    rMuDrop := 0.0;
    rStickIndex := 0.0;
    nLevel := 0;
    FC_DL_MachineSlideStickSlipIndexCalc := 0.0;
    RETURN;
END_IF;

rStickIndex := DL_GAIN * rRippleRatio * rMuDrop;

// 段 6｜判级
IF rStickIndex > DL_HI THEN
    nLevel := 2;
ELSIF rStickIndex > DL_MID THEN
    nLevel := 1;
END_IF;

FC_DL_MachineSlideStickSlipIndexCalc := rStickIndex;
END_FUNCTION
