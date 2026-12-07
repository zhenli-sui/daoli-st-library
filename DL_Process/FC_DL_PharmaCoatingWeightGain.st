(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaCoatingWeightGain
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   包衣增重计算：由包衣前后单片（或片床）质量差算增重百分比，并按包衣液固含量
 *   折算固体物料用量。
 *   增重的分母是"片芯质量"而不是"包衣后质量"：用后者会让增重系统性偏小，
 *   目标 3% 的薄衣实际做到 2.91%，长期累积就是含量均匀度漂移。
 *   固含量折算里 100 与 kg/g 的两个换算最容易漏：漏 /100 会把用量放大 100 倍，
 *   漏 /1000 会缩小 1000 倍，两者都是"批次记录对不上"的典型来源。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 《Pharmaceutical Coating Technology》第 4 章（增重与固含量衡算）、
 *                         中国药典 2020 版 通则 0101 片剂（包衣增重检查）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 质量单位 g/片；增重与偏差均为百分比；rCoreW<=0 判无效
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rCoreW     包衣前平均片芯质量 [g]
//   rCoatedW   包衣后平均片质量 [g]
//   rTargetPct 目标增重 [%]（相对片芯）
//   rTolPct    允许偏差 [%]（相对目标值的绝对百分点）
//   rPieces    批内片数；rSolidPct 包衣液固含量 [%]
// 计算口径 / formula:
//   增重 = (rCoatedW - rCoreW)/rCoreW×100（分母是片芯！）
//   固料用量[kg] = (rCoatedW-rCoreW)/1000 × rPieces × rSolidPct/100
//   bPass = |增重 - 目标| <= rTolPct
// 调用示例 / usage:
//   bOk := FC_DL_PharmaCoatingWeightGain(rCoreW := 0.250, rCoatedW := 0.2578,
//           rTargetPct := 3.0, rTolPct := 0.3, rPieces := 250000.0, rSolidPct := 12.0,
//           rGainPct => rG, bPass => bP, rSolidUsedKg => rUse);
// 扫描周期 / 每锅包衣结束时算一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaCoatingWeightGain : BOOL
VAR_INPUT
    rCoreW     : REAL;
    rCoatedW   : REAL;
    rTargetPct : REAL;
    rTolPct    : REAL;
    rPieces    : REAL;
    rSolidPct  : REAL;
END_VAR
VAR_OUTPUT
    rGainPct    : REAL;
    rDevPct     : REAL;
    rSolidUsedKg: REAL;
    rCoatedMassKg: REAL;
    bPass       : BOOL;
    bValid      : BOOL;
END_VAR

rGainPct := 0.0;
rDevPct := 0.0;
rSolidUsedKg := 0.0;
rCoatedMassKg := 0.0;
bPass := FALSE;
bValid := FALSE;

IF (rCoreW > 0.0) AND (rCoatedW > 0.0) THEN
    // 段 1｜增重（分母片芯）
    rGainPct := (rCoatedW - rCoreW) / rCoreW * 100.0;
    rDevPct := rGainPct - rTargetPct;

    // 段 2｜固料用量：g/片 -> kg 需要 /1000，固含量 % 需要 /100
    IF (rPieces > 0.0) AND (rSolidPct > 0.0) THEN
        rSolidUsedKg := (rCoatedW - rCoreW) / 1000.0 * rPieces * rSolidPct / 100.0;
        rCoatedMassKg := rCoatedW / 1000.0 * rPieces;
    END_IF;

    bPass := ABS(rDevPct) <= rTolPct;
    bValid := TRUE;
END_IF;

FC_DL_PharmaCoatingWeightGain := bPass;
END_FUNCTION
