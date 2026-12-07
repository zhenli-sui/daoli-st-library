(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicKilnFiringCurveCheck
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   烧成曲线在线校核：升温速率是否落在工艺窗口内、保温时间是否达标，输出两条独立判据与总判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；速率窗口含边界（闭区间），保温判据独立于速率，避免一票否决掩盖另一项超标
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rRateNow       : REAL                     ｜ 当前升温速率（K/min）
// [IN  ] rRateMin       : REAL                     ｜ 工艺速率下限（K/min）
// [IN  ] rRateMax       : REAL                     ｜ 工艺速率上限（K/min）
// [IN  ] rSoakMin       : REAL                     ｜ 已保温时间（min）
// [IN  ] rSoakReq       : REAL                     ｜ 要求保温时间（min）
// [OUT ] bRateOk        : BOOL                     ｜ 速率合格
// [OUT ] bSoakOk        : BOOL                     ｜ 保温合格
// [OUT ] bPass          : BOOL                     ｜ 整条曲线合格
// [OUT ] rRateDev       : REAL                     ｜ 速率越界量（K/min，0 表示未越界）
// [LOC ] rDev           : REAL                     ｜ 越界量
// 计算口径 / formula:
//   rate_ok=min≤rate≤max；soak_ok=soak≥req；pass=两者与；dev=max(min-rate, rate-max, 0)
// 调用示例 / usage:
//   r := FC_DL_CeramicKilnFiringCurveCheck(rRateNow := 4.5, rRateMin := 2.0, rRateMax := 5.0,
//                rSoakMin := 25.0, rSoakReq := 30.0, bRateOk => TRUE,
//                bSoakOk => FALSE, bPass => FALSE, rRateDev => 0.0);
//   // 速率 4.5 在 2~5 窗口内合格，保温差 5 min → 总判定不合格 → bRateOk=TRUE；bSoakOk=FALSE；bPass=FALSE；rRateDev=0.0
// 扫描周期 / scan:  每 30~60 s 一次；升温速率宜用最近 5 min 温度的线性回归斜率，不用两点差分
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicKilnFiringCurveCheck : BOOL
VAR_INPUT
    rRateNow       : REAL                      ;  // 当前升温速率（K/min） / 
    rRateMin       : REAL                      ;  // 工艺速率下限（K/min） / 
    rRateMax       : REAL                      ;  // 工艺速率上限（K/min） / 
    rSoakMin       : REAL                      ;  // 已保温时间（min） / 
    rSoakReq       : REAL                      ;  // 要求保温时间（min） / 
END_VAR
VAR_OUTPUT
    bRateOk        : BOOL                      ;  // 速率合格 / 
    bSoakOk        : BOOL                      ;  // 保温合格 / 
    bPass          : BOOL                      ;  // 整条曲线合格 / 
    rRateDev       : REAL                      ;  // 速率越界量（K/min，0 表示未越界） / 
END_VAR
VAR
    rDev           : REAL                      ;  // 越界量 / 
END_VAR
VAR CONSTANT
    R153_VER : REAL := 1.0;  // 版本占位，防空段 / placeholder
END_VAR
bRateOk := (rRateNow >= rRateMin) AND (rRateNow <= rRateMax);
bSoakOk := rSoakMin >= rSoakReq;
bPass := bRateOk AND bSoakOk;
rDev := 0.0;
IF rRateNow < rRateMin THEN
    rDev := rRateMin - rRateNow;
ELSIF rRateNow > rRateMax THEN
    rDev := rRateNow - rRateMax;
END_IF;
rRateDev := rDev;
END_FUNCTION
