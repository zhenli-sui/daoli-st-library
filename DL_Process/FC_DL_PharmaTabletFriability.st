(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaTabletFriability
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   片剂脆碎度与硬度合规判定：脆碎度 =（试验前质量 - 试验后质量）/试验前质量×100，
 *   同时校核硬度是否落在范围内，并统计破损片数。
 *   脆碎度的分母是试验前质量，不是试验后；写反会让结果偏大 1% 左右，
 *   恰好把边缘批判成不合格（或反过来）。破损片是独立否决项：标准允许一定脆碎度，
 *   但不允许出现裂片，二者不能互相抵消。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 中国药典 2020 版 通则 0923（脆碎度检查法）、通则 0712（硬度检查）、
 *                         USP <1216>（片剂脆碎度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 质量 g；硬度 N；脆碎度上限典型 1.0%（糖衣片另有规定）；破损片数>0 直接不合格
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rM0        试验前总质量 [g]（通常 10 片或约 6.5 g）
//   rM1        试验后总质量 [g]
//   rHardness  平均硬度 [N]
//   rFriLimit  脆碎度上限 [%]，典型 1.0
//   rHardLo/rHardHi 硬度合格区间 [N]
//   nBroken    破损/裂片数（>0 即不合格）
// 计算口径 / formula:
//   脆碎度 = (rM0 - rM1)/rM0×100；bPass = 脆碎度<=限 且 硬度在区间 且 无破损
//   质量损失为负（试验后变重）判数据异常，不给"合格"
// 调用示例 / usage:
//   bOk := FC_DL_PharmaTabletFriability(rM0 := 6.512, rM1 := 6.470,
//           rHardness := 78.0, rFriLimit := 1.0, rHardLo := 50.0, rHardHi := 100.0,
//           nBroken := 0, rFriPct => rF, bPass => bP);
// 扫描周期 / 每批抽检一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaTabletFriability : BOOL
VAR_INPUT
    rM0       : REAL;
    rM1       : REAL;
    rHardness : REAL;
    rFriLimit : REAL;
    rHardLo   : REAL;
    rHardHi   : REAL;
    nBroken   : INT;
END_VAR
VAR_OUTPUT
    rFriPct  : REAL;
    bFriOk   : BOOL;
    bHardOk  : BOOL;
    bBrokenOk: BOOL;
    bPass    : BOOL;
    bDataBad : BOOL;   // 质量损失为负或超出 5%（称量/记录错误）
    bValid   : BOOL;
END_VAR

rFriPct := 0.0;
bFriOk := FALSE;
bHardOk := FALSE;
bBrokenOk := FALSE;
bPass := FALSE;
bDataBad := FALSE;
bValid := FALSE;

IF rM0 > 0.0 THEN
    // 段 1｜脆碎度（分母为试验前质量）
    rFriPct := (rM0 - rM1) / rM0 * 100.0;

    // 段 2｜数据合理性：负值或超 5% 说明称量/录入错了，不能当真实结果
    IF (rFriPct < 0.0) OR (rFriPct > 5.0) THEN
        bDataBad := TRUE;
    END_IF;

    // 段 3｜三项独立判据，全部成立才合格（不允许互相抵消）
    bFriOk := (rFriPct <= rFriLimit) AND (NOT bDataBad);
    bHardOk := (rHardness >= rHardLo) AND (rHardness <= rHardHi);
    bBrokenOk := (nBroken <= 0);

    bPass := bFriOk AND bHardOk AND bBrokenOk;
    bValid := TRUE;
END_IF;

FC_DL_PharmaTabletFriability := bPass;
END_FUNCTION
