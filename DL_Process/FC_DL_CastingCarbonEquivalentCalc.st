(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingCarbonEquivalentCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造铁液冶金
 * 功能 (Function)       :
 *   灰铸铁的碳当量 CE 与共晶度 Sc：
 *     CE = C + (Si + P)/3
 *     Sc = C / (4.26 − 0.317·Si − 0.27·P)
 *   并据 Sc 判亚共晶 / 共晶 / 过共晶（决定石墨形态与收缩倾向）。
 *   ① CE 与 Sc 不是一回事：CE 只看当量，Sc 还看“离共晶点多远”，
 *      两者在 Si 偏高时会给出相反结论，工艺上必须同时报；
 *   ② 公式分母会随 Si/P 升高变小，Si > 13% 时趋于 0 甚至为负，
 *      这类成分已不属于本式的适用范围，必须拒绝而不是给出荒谬的 Sc；
 *   ③ 用 CE 判牌号（HT250/HT300）只是粗判，强度还取决于冷却速率与孕育，
 *      本件只做成分口径，不给牌号承诺。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 1 卷
 *                         （铸铁）第 3 章碳当量与共晶度定义；GB/T 9439 灰铸铁件
 *                         附录 A（化学成分与组织判据）；C. F. Walton 共晶度式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 成分入参为质量百分比（3.45 表示 3.45%），非小数
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rC  : 碳 % 2.8..4.2
//   rSi : 硅 % 1.0..3.5
//   rP  : 磷 % 0..0.3
// 输出：
//   rCe      : 碳当量 %
//   rSc      : 共晶度（无量纲，1.0 为共晶点）
//   nType    : 0 亚共晶(<0.95) / 1 近共晶(0.95..1.05) / 2 过共晶(>1.05)
// 计算口径 / formula:
//   CE = C + (Si+P)/3 ；Sc = C/(4.26 − 0.317·Si − 0.27·P)
// 调用示例 / usage:
//   bOk := FC_DL_CastingCarbonEquivalentCalc(rC := 3.45, rSi := 2.10, rP := 0.05,
//            rCe => rCe, rSc => rSc, nType => nTy);
// 扫描周期 / 每炉次光谱分析结果到达时算一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 适用范围 / scope: 灰铸铁（片状石墨）；球墨铸铁的共晶度式系数不同，不可直接套用
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingCarbonEquivalentCalc : BOOL
VAR_INPUT
    rC  : REAL;
    rSi : REAL;
    rP  : REAL;
END_VAR
VAR_OUTPUT
    rCe   : REAL;
    rSc   : REAL;
    nType : INT;
    nErr  : INT;   // 0 正常 / 1 碳越界 / 2 硅越界 / 3 磷越界 / 4 分母趋零（超出适用成分）
END_VAR
VAR
    rDen : REAL;
END_VAR

// 段 1｜预置
rCe := 0.0;
rSc := 0.0;
nType := 0;
nErr := 0;

// 段 2｜守卫
IF (rC < 2.0) OR (rC > 5.0) THEN
    nErr := 1;
    FC_DL_CastingCarbonEquivalentCalc := FALSE;
    RETURN;
END_IF;
IF (rSi < 0.0) OR (rSi > 4.5) THEN
    nErr := 2;
    FC_DL_CastingCarbonEquivalentCalc := FALSE;
    RETURN;
END_IF;
IF (rP < 0.0) OR (rP > 0.5) THEN
    nErr := 3;
    FC_DL_CastingCarbonEquivalentCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜碳当量
rCe := rC + (rSi + rP) / 3.0;

// 段 4｜共晶度（分母保护）
rDen := 4.26 - 0.317 * rSi - 0.27 * rP;
IF rDen <= 0.5 THEN
    nErr := 4;      // 已超出本式适用成分，再算下去 Sc 会异常放大
    FC_DL_CastingCarbonEquivalentCalc := FALSE;
    RETURN;
END_IF;
rSc := rC / rDen;

// 段 5｜判型
IF rSc < 0.95 THEN
    nType := 0;
ELSIF rSc <= 1.05 THEN
    nType := 1;
ELSE
    nType := 2;
END_IF;
FC_DL_CastingCarbonEquivalentCalc := TRUE;
END_FUNCTION
