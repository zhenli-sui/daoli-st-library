(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingMgTreatCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造球化处理
 * 功能 (Function)       :
 *   球墨铸铁球化剂加入量：先按原铁水含硫量算“脱硫消耗的镁”，再加上
 *   目标残余镁，除以球化剂的镁含量与吸收率。
 *   ① 顺序不能反：先把目标残余镁算进加入量、再扣脱硫，会得到偏小的量，
 *      表现为“球化不良、石墨开花”，且越是高硫废钢越严重；
 *   ② 硫是消耗镁的主导项：S 从 0.02% 升到 0.06%，镁消耗接近翻倍；
 *   ③ 吸收率（回收率）随包型、覆盖剂、处理温度变化，按 0.45~0.65 给，
 *      不能沿用灰铁孕育的 0.9，否则加入量只有实际需要的一半。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 1 卷（铸铁）
 *                         第 6 章球化处理与残余镁控制；GB/T 1348 球墨铸铁件
 *                         附录 A（球化剂加入量与残余镁）；Mg-S 反应计量
 *                         近似“每 1% S 消耗 1.75% Mg”
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 全部按 % / 小数；输出加入量为占铁水质量的 %
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSInitPct    : 原铁水含硫 % 0.01..0.15
//   rSTargetPct  : 处理后目标硫 %（典型 0.010..0.020）
//   rMgResidPct  : 目标残余镁 %（典型 0.035..0.055）
//   rFeSiMgPct   : 球化剂镁含量 %（FeSiMg5 → 5.0；FeSiMg8 → 8.0）
//   rRecovery    : 镁吸收率 0.40..0.70
//   rSFactor     : 脱硫镁耗系数（每 1% S 消耗的 Mg%，经验 1.75）
// 输出：
//   rMgLossPct   : 脱硫消耗镁 %
//   rAddPct      : 球化剂加入量（占铁水质量）%
//   rMgTotalPct  : 需投入的总镁量 %
// 计算口径 / formula:
//   Mg_loss = rSFactor × max(0, S_init − S_target)
//   Mg_total = Mg_loss + Mg_resid ；Add% = Mg_total / (FeSiMg%/100 × recovery)
// 调用示例 / usage:
//   bOk := FC_DL_CastingMgTreatCalc(rSInitPct := 0.045, rSTargetPct := 0.015,
//            rMgResidPct := 0.045, rFeSiMgPct := 5.0, rRecovery := 0.50,
//            rSFactor := 1.75, rAddPct => rA, rMgTotalPct => rM);
// 扫描周期 / 每包处理前算一次；铁水硫含量变化超过 0.005% 时须重算
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 适用范围 / scope: 冲入法/喂丝法球化；转包法吸收率差异大，须按实测标定 rRecovery
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingMgTreatCalc : BOOL
VAR_INPUT
    rSInitPct   : REAL;
    rSTargetPct : REAL;
    rMgResidPct : REAL;
    rFeSiMgPct  : REAL;
    rRecovery   : REAL;
    rSFactor    : REAL;
END_VAR
VAR_OUTPUT
    rMgLossPct  : REAL;
    rMgTotalPct : REAL;
    rAddPct     : REAL;
    nErr        : INT;   // 0 正常 / 1 硫越界 / 2 残余镁越界 / 3 球化剂镁含量非法 / 4 吸收率非法 / 5 系数非法 / 6 目标硫高于原始硫
END_VAR
VAR
    rDs : REAL;
END_VAR

// 段 1｜预置
rMgLossPct := 0.0;
rMgTotalPct := 0.0;
rAddPct := 0.0;
nErr := 0;

// 段 2｜守卫
IF (rSInitPct < 0.0) OR (rSInitPct > 0.30) OR (rSTargetPct < 0.0) OR (rSTargetPct > 0.10) THEN
    nErr := 1;
    FC_DL_CastingMgTreatCalc := FALSE;
    RETURN;
END_IF;
IF (rMgResidPct < 0.01) OR (rMgResidPct > 0.12) THEN
    nErr := 2;
    FC_DL_CastingMgTreatCalc := FALSE;
    RETURN;
END_IF;
IF (rFeSiMgPct <= 0.5) OR (rFeSiMgPct > 30.0) THEN
    nErr := 3;
    FC_DL_CastingMgTreatCalc := FALSE;
    RETURN;
END_IF;
IF (rRecovery <= 0.1) OR (rRecovery > 0.95) THEN
    nErr := 4;
    FC_DL_CastingMgTreatCalc := FALSE;
    RETURN;
END_IF;
IF (rSFactor <= 0.0) OR (rSFactor > 5.0) THEN
    nErr := 5;
    FC_DL_CastingMgTreatCalc := FALSE;
    RETURN;
END_IF;
IF rSTargetPct > rSInitPct THEN
    nErr := 6;      // 球化不增硫，目标高于原始只能是录入错
    FC_DL_CastingMgTreatCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜脱硫耗镁
rDs := rSInitPct - rSTargetPct;
rMgLossPct := rSFactor * rDs;

// 段 4｜总镁与加入量（先扣硫再加残余）
rMgTotalPct := rMgLossPct + rMgResidPct;
rAddPct := rMgTotalPct / ((rFeSiMgPct / 100.0) * rRecovery);
FC_DL_CastingMgTreatCalc := TRUE;
END_FUNCTION
