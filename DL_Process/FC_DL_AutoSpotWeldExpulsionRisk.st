(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoSpotWeldExpulsionRisk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·焊装
 * 功能 (Function)       :
 *   点焊飞溅风险：用动态电阻下降率与电流密度双判据。
 *   飞溅的物理过程是熔核长大到压不住液态金属、从板缝挤出，在动态电阻曲线上表现为
 *   峰值后异常陡的下降（正常下降是缓的），所以下降率是第一个判据。
 *   第二个判据是电流密度：端面直径磨损后面积变大、同样电流下密度下降，
 *   操作工常靠加大电流补偿，一旦密度超过 0.55 kA/mm² 就进入飞溅区。
 *   两个判据任一越限即报警，且分开输出原因，便于区分“电流给大了”与“电极该修了”。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；ISO 14373、AWS D8.9M 第 7 章（飞溅缺陷）、动态电阻法（Miyachi/Obara 焊机工艺手册第 5 章）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；端面直径或厚度越界返回 FALSE；下降率按 (Rmax−Rmin)/Rmax 定义
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRmax_mOhm    : REAL                     ｜ 动态电阻峰值 mΩ
// [IN  ] fRmin_mOhm    : REAL                     ｜ 峰值后最低点 mΩ
// [IN  ] fCurrent_kA   : REAL                     ｜ 焊接电流 kA
// [IN  ] fTipDia_mm    : REAL                     ｜ 电极端面直径 mm（新 6，磨损后 8~10）
// [IN  ] fDensityLimit : REAL                     ｜ 电流密度上限 kA/mm²（典型 0.55）
// [IN  ] fDropLimit    : REAL                     ｜ 电阻下降率上限 0~1（典型 0.35）
// [OUT ] fDropRatio    : REAL                     ｜ 电阻下降率
// [OUT ] fDensity      : REAL                     ｜ 电流密度 kA/mm²
// [OUT ] bRiskDrop     : BOOL                     ｜ 下降率越限
// [OUT ] bRiskDensity  : BOOL                     ｜ 电流密度越限
// 计算口径 / formula: drop=(Rmax−Rmin)/Rmax；J=I/(π×(d/2)²)
// 调用示例 / usage:
//   bOk := FC_DL_AutoSpotWeldExpulsionRisk(fRmax_mOhm := 0.42, fRmin_mOhm := 0.22,
//            fCurrent_kA := 11.5, fTipDia_mm := 8.0, fDensityLimit := 0.55,
//            fDropLimit := 0.35, fDropRatio => fDrop, fDensity => fJ,
//            bRiskDrop => bRD, bRiskDensity => bRJ);
//   // drop = (0.42−0.22)/0.42 = 0.476 > 0.35 → 下降率越限；
//   // J = 11.5/(π×16) = 0.229 kA/mm² < 0.55 → 密度正常，问题在电流爬升太快不在电流大
// 扫描周期 / scan:  每个焊点焊接结束后调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoSpotWeldExpulsionRisk : BOOL
VAR_INPUT
    fRmax_mOhm     : REAL;
    fRmin_mOhm     : REAL;
    fCurrent_kA    : REAL;
    fTipDia_mm     : REAL;
    fDensityLimit  : REAL;
    fDropLimit     : REAL;
END_VAR
VAR_OUTPUT
    fDropRatio     : REAL;
    fDensity       : REAL;
    bRiskDrop      : BOOL;
    bRiskDensity   : BOOL;
END_VAR
VAR
    fArea          : REAL;
END_VAR
FC_DL_AutoSpotWeldExpulsionRisk := FALSE;
fDropRatio := 0.0; fDensity := 0.0; bRiskDrop := FALSE; bRiskDensity := FALSE;

// 段 1｜输入域
IF (fRmax_mOhm <= 0.0) OR (fRmin_mOhm < 0.0) OR (fRmin_mOhm > fRmax_mOhm) THEN
    RETURN;
END_IF;
IF (fCurrent_kA <= 0.0) OR (fCurrent_kA > 40.0) THEN
    RETURN;
END_IF;
IF (fTipDia_mm < 3.0) OR (fTipDia_mm > 16.0) THEN
    RETURN;
END_IF;

// 段 2｜下降率：飞溅的第一判据
fDropRatio := (fRmax_mOhm - fRmin_mOhm) / fRmax_mOhm;
IF fDropRatio > fDropLimit THEN
    bRiskDrop := TRUE;
END_IF;

// 段 3｜电流密度：端面磨损后的第二判据
fArea := 3.14159265 * (fTipDia_mm * 0.5) * (fTipDia_mm * 0.5);
fDensity := fCurrent_kA / fArea;
IF fDensity > fDensityLimit THEN
    bRiskDensity := TRUE;
END_IF;
FC_DL_AutoSpotWeldExpulsionRisk := TRUE;
END_FUNCTION
