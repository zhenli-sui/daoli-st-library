(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistNeutralGroundSelect
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·接地选线
 * 功能 (Function)       :
 *   小电流接地系统单相接地选线：按零序电流幅值选最大，用幅值集中度给置信度。
 *   只用幅值不够——多条出线电缆长度相近时幅值差可能只有 10%，
 *   所以给 fConfidence = Imax/ΣI，并给 bAmbiguous（次大 ≥80% 最大）提示人工确认。
 *   相位判据保留在输入里但不参与自动选线：零序相位受 CT 极性影响，
 *   现场接反的情况很常见，用它做自动判断会系统性选错。
 *   选线结果只做提示，跳闸仍由保护决定（小电流接地系统允许带故障运行 2 h）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；DL/T 584、GB 50052、小电流接地系统单相接地选线（DL/T 872 配网自动化）、GB/T 14285（继电保护和安全自动装置）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；出线数越界或零序电流为负返回 FALSE；bAmbiguous 为真时结果需人工确认
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nFeeders      : INT                      ｜ 出线数 3..8
// [IN  ] aZeroI_mA     : ARRAY[0..7] OF REAL      ｜ 各出线零序电流 mA
// [IN  ] aZeroAng      : ARRAY[0..7] OF REAL      ｜ 各出线零序相位 °（仅记录）
// [IN  ] fMinPickup_mA : REAL                     ｜ 启动门槛 mA（低于此值判无接地）
// [OUT ] nSelected     : INT                      ｜ 选中出线索引（−1 无接地）
// [OUT ] fConfidence   : REAL                     ｜ 幅值集中度 %
// [OUT ] bAmbiguous    : BOOL                     ｜ 次大 ≥80% 最大，需人工确认
// [OUT ] bGrounded     : BOOL                     ｜ 存在接地（最大零序 ≥ 门槛）
// 计算口径 / formula: Imax=max(Ii)；conf=Imax/ΣI×100；ambiguous: I2nd≥0.8×Imax
// 调用示例 / usage:
//   bOk := FC_DL_DistNeutralGroundSelect(nFeeders := 6, aZeroI_mA := aI,
//            aZeroAng := aA, fMinPickup_mA := 100.0, nSelected => nSel,
//            fConfidence => fC, bAmbiguous => bAmb, bGrounded => bG);
//   // aI = [12, 18, 640, 25, 15, 9]：最大 640 mA ≥ 100 → 选中 2 号出线
//   // 集中度 640/719 = 89% → 不模糊，可直接报“2 号出线接地”
// 扫描周期 / scan:  每 1 s 调用一次（接地选线为慢速逻辑）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistNeutralGroundSelect : BOOL
VAR_INPUT
    nFeeders       : INT;
    aZeroI_mA      : ARRAY[0..7] OF REAL;
    aZeroAng       : ARRAY[0..7] OF REAL;
    fMinPickup_mA  : REAL;
END_VAR
VAR_OUTPUT
    nSelected      : INT;
    fConfidence    : REAL;
    bAmbiguous     : BOOL;
    bGrounded      : BOOL;
END_VAR
VAR
    i              : INT;
    fMax           : REAL;
    fMax2          : REAL;
    fSum           : REAL;
    nIdx           : INT;
END_VAR
FC_DL_DistNeutralGroundSelect := FALSE;
nSelected := -1; fConfidence := 0.0; bAmbiguous := FALSE; bGrounded := FALSE;

// 段 1｜输入域
IF (nFeeders < 3) OR (nFeeders > 8) THEN
    RETURN;
END_IF;
IF fMinPickup_mA <= 0.0 THEN
    RETURN;
END_IF;

// 段 2｜最大/次大/合计
fMax := -1.0;
fMax2 := -1.0;
fSum := 0.0;
nIdx := -1;
FOR i := 0 TO nFeeders - 1 DO
    IF aZeroI_mA[i] < 0.0 THEN
        RETURN;
    END_IF;
    fSum := fSum + aZeroI_mA[i];
    IF aZeroI_mA[i] > fMax THEN
        fMax2 := fMax;
        fMax := aZeroI_mA[i];
        nIdx := i;
    ELSIF aZeroI_mA[i] > fMax2 THEN
        fMax2 := aZeroI_mA[i];
    END_IF;
END_FOR;

// 段 3｜门槛与集中度
IF fMax < fMinPickup_mA THEN
    bGrounded := FALSE;
    FC_DL_DistNeutralGroundSelect := TRUE;
    RETURN;
END_IF;
bGrounded := TRUE;
nSelected := nIdx;
IF fSum > 0.0 THEN
    fConfidence := fMax / fSum * 100.0;
END_IF;

// 段 4｜次大接近最大 → 模糊，交人工
IF fMax2 >= (0.8 * fMax) THEN
    bAmbiguous := TRUE;
END_IF;
FC_DL_DistNeutralGroundSelect := TRUE;
END_FUNCTION
