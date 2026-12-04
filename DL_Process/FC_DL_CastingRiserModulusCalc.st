(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingRiserModulusCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造冒口设计
 * 功能 (Function)       :
 *   按模数法定冒口尺寸：冒口模数取铸件（被补缩热节）模数的 k 倍，
 *   再由模数与高径比反算圆柱冒口的直径与高度。
 *   ① k 必须 >1：等模数冒口凝固时间与铸件相同，凝固末期反而从铸件吸热，
 *      补缩通道提前封死；球铁自补缩强，k 取 1.1~1.2；铸钢取 1.2~1.3；
 *   ② 由模数反算直径时，高径比进公式的方式容易被写反：
 *      圆柱（含上下端面散热）M = D·H/(4H + 2D)，令 H = r·D 得 D = M·(4r+2)/r，
 *      漏掉“+2D”端面项会把直径算小 30% 以上，冒口看似合格却不补缩；
 *   ③ 冒口颈（内浇口）模数应介于铸件与冒口之间，本件不涉，另件处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 5 卷
 *                         （铸造工艺）第 3 章模数法与冒口设计；GB/T 2100
 *                         不锈耐酸钢铸件附录（冒口模数系数）；N. Chvorinov
 *                         模数理论（模数比与凝固时间比平方关系）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 长度单位 cm，输出直径与高度同为 cm
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rCastingModulusCm : 被补缩热节的模数 V/A cm（由三维或经验估）
//   rSafetyK          : 冒口/铸件模数比，铸钢 1.2..1.3、球铁 1.1..1.2
//   rHdRatio          : 冒口高径比 H/D，明冒口 1.2..1.8，暗冒口 1.0..1.5
// 输出：
//   rRiserModulusCm : 冒口目标模数 cm
//   rDiaCm          : 冒口直径 cm
//   rHeightCm       : 冒口高度 cm
//   rVolumeCm3      : 冒口体积 cm³（供金属平衡核算）
// 计算口径 / formula:
//   Mr = k·Mc ；D = Mr·(4r+2)/r ；H = r·D ；V = π·D²·H/4
// 调用示例 / usage:
//   bOk := FC_DL_CastingRiserModulusCalc(rCastingModulusCm := 3.2, rSafetyK := 1.25,
//            rHdRatio := 1.5, rRiserModulusCm => rMr, rDiaCm => rD, rHeightCm => rH);
// 扫描周期 / 工艺设计阶段算一次；同一铸件改浇注系统时须重算
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 适用范围 / scope: 圆柱形明/暗冒口；侧冒口与发热冒口需另加效率系数
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingRiserModulusCalc : BOOL
VAR_INPUT
    rCastingModulusCm : REAL;
    rSafetyK          : REAL;
    rHdRatio          : REAL;
END_VAR
VAR_OUTPUT
    rRiserModulusCm : REAL;
    rDiaCm          : REAL;
    rHeightCm       : REAL;
    rVolumeCm3      : REAL;
    nErr            : INT;   // 0 正常 / 1 铸件模数非法 / 2 模数比非法 / 3 高径比非法
END_VAR

// 段 1｜预置
rRiserModulusCm := 0.0;
rDiaCm := 0.0;
rHeightCm := 0.0;
rVolumeCm3 := 0.0;
nErr := 0;

// 段 2｜守卫
IF (rCastingModulusCm <= 0.0) OR (rCastingModulusCm > 200.0) THEN
    nErr := 1;
    FC_DL_CastingRiserModulusCalc := FALSE;
    RETURN;
END_IF;
IF (rSafetyK <= 1.0) OR (rSafetyK > 2.0) THEN
    nErr := 2;      // 等于 1 或小于 1 不形成补缩压差
    FC_DL_CastingRiserModulusCalc := FALSE;
    RETURN;
END_IF;
IF (rHdRatio <= 0.2) OR (rHdRatio > 4.0) THEN
    nErr := 3;
    FC_DL_CastingRiserModulusCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜模数比
rRiserModulusCm := rCastingModulusCm * rSafetyK;

// 段 4｜由 M = D·H/(4H+2D)、H = r·D 反解
rDiaCm := rRiserModulusCm * (4.0 * rHdRatio + 2.0) / rHdRatio;
rHeightCm := rHdRatio * rDiaCm;

// 段 5｜体积
rVolumeCm3 := 3.14159265 * rDiaCm * rDiaCm * rHeightCm / 4.0;
FC_DL_CastingRiserModulusCalc := TRUE;
END_FUNCTION
