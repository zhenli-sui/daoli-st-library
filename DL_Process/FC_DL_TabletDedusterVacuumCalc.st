(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TabletDedusterVacuumCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药压片除尘
 * 功能 (Function)       :
 *   压片机出片除尘的吸风量核算：按吸口条缝面积与目标捕集风速算所需风量，
 *   再反算片剂表面的实际流速并做“吹飞”上限校核。
 *   ① 条缝风速与片剂表面风速不是一回事：条缝处风速高但衰减极快，
 *      用条缝风速直接当“能吸走粉尘”的证据是常见误判，必须按片距与吸口距离折减；
 *   ② 吸走粉尘需要 1.0~1.5 m/s 的捕集风速，而吹飞片剂只要 15 m/s 量级，
 *      两个判据差一个数量级，故上限校验必须独立做，不能并入下限；
 *   ③ 风量单位换算是本件最容易错的一步：条缝面积用 mm² 时除以 1e6 得 m²，
 *      ×3600 才到 m³/h，漏乘 3600 会得到小 3600 倍的荒谬结果。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ACGIH《Industrial
 *                         Ventilation》第 3 章（捕集风速与条缝吸口）第 28 版；
 *                         《药品生产质量管理规范》（2010 修订）附录一第 9 章
 *                         （压片除尘与交叉污染控制）；设备手册除尘接口参数
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 几何量单位 mm，风速单位 m/s，风量输出 m³/h
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSlotWidthMm  : 吸口条缝宽度 mm
//   rSlotLenMm    : 吸口条缝长度 mm
//   rCaptureMps   : 目标捕集风速 m/s（粉尘 1.0..1.5）
//   rDistMm       : 吸口中心到片剂表面的距离 mm
//   rMaxSurfMps   : 片剂表面允许的最大风速 m/s（防吹飞，典型 12..18）
//   rActualFlowM3h: 现场实际风量 m³/h（由风量计或风机曲线给出）
// 输出：
//   rFlowM3h      : 所需风量 m³/h
//   rSurfMps      : 按自由射流衰减估算的片剂表面风速 m/s
//   bAdequate     : 实测风量是否达到所需风量
//   bNoBlowAway   : 表面风速是否在吹飞上限内
// 计算口径 / formula:
//   A = w×L/1e6 (m²)；Q = A×capture×3600 (m³/h)
//   条缝自由射流近似：v(x) = v0 × 0.2 / (x/w)^0.5（x 为距缝距离，w 为缝宽）
// 调用示例 / usage:
//   bOk := FC_DL_TabletDedusterVacuumCalc(rSlotWidthMm := 8.0, rSlotLenMm := 300.0,
//            rCaptureMps := 1.2, rDistMm := 40.0, rMaxSurfMps := 15.0,
//            rFlowM3h => rQ, rSurfMps => rV, bAdequate => bA, bNoBlowAway => bN);
// 扫描周期 / 换品种或调风速时算一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TabletDedusterVacuumCalc : BOOL
VAR_INPUT
    rSlotWidthMm : REAL;
    rSlotLenMm   : REAL;
    rCaptureMps  : REAL;
    rDistMm      : REAL;
    rMaxSurfMps  : REAL;
    rActualFlowM3h : REAL;
END_VAR
VAR_OUTPUT
    rReqFlowM3h : REAL;
    rSlotMps    : REAL;
    rFlowM3h    : REAL;
    rSurfMps    : REAL;
    bAdequate   : BOOL;
    bNoBlowAway : BOOL;
    nErr        : INT;   // 0 正常 / 1 缝宽非法 / 2 缝长非法 / 3 捕集风速非法 / 4 距离非法 / 5 上限非法 / 6 实测风量为负 / 6 实测风量为负
END_VAR
VAR
    rAreaM2 : REAL;
    rRatio  : REAL;
END_VAR

// 段 1｜预置
rReqFlowM3h := 0.0;
rSlotMps := 0.0;
rFlowM3h := 0.0;
rSurfMps := 0.0;
bAdequate := FALSE;
bNoBlowAway := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rSlotWidthMm <= 0.0) OR (rSlotWidthMm > 100.0) THEN
    nErr := 1;
    FC_DL_TabletDedusterVacuumCalc := FALSE;
    RETURN;
END_IF;
IF (rSlotLenMm <= 0.0) OR (rSlotLenMm > 2000.0) THEN
    nErr := 2;
    FC_DL_TabletDedusterVacuumCalc := FALSE;
    RETURN;
END_IF;
IF (rCaptureMps <= 0.0) OR (rCaptureMps > 10.0) THEN
    nErr := 3;
    FC_DL_TabletDedusterVacuumCalc := FALSE;
    RETURN;
END_IF;
IF (rDistMm <= 0.0) OR (rDistMm > 500.0) THEN
    nErr := 4;
    FC_DL_TabletDedusterVacuumCalc := FALSE;
    RETURN;
END_IF;
IF (rMaxSurfMps <= 0.0) OR (rMaxSurfMps > 40.0) THEN
    nErr := 5;
    FC_DL_TabletDedusterVacuumCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜所需风量：mm² → m² 除 1e6，m³/s → m³/h 乘 3600
rAreaM2 := rSlotWidthMm * rSlotLenMm / 1000000.0;
rFlowM3h := rAreaM2 * rCaptureMps * 3600.0;
rReqFlowM3h := rFlowM3h;

// 段 4｜实际条缝风速（必须由实测风量反算，不能把目标值当实际值）
IF rActualFlowM3h < 0.0 THEN
    nErr := 6;
    FC_DL_TabletDedusterVacuumCalc := FALSE;
    RETURN;
END_IF;
rSlotMps := rActualFlowM3h / 3600.0 / rAreaM2;

// 段 5｜距离折减（自由射流近似，只用无量纲比，量纲保持一致）
rRatio := rDistMm / rSlotWidthMm;
IF rRatio < 0.001 THEN
    rRatio := 0.001;              // 贴在缝口，不做无限大折减
END_IF;
rSurfMps := rSlotMps * 0.2 / SQRT(rRatio);

// 段 6｜双判据（下限达标 / 上限不吹飞）
IF rActualFlowM3h >= rReqFlowM3h THEN
    bAdequate := TRUE;
END_IF;
IF rSurfMps <= rMaxSurfMps THEN
    bNoBlowAway := TRUE;
END_IF;
FC_DL_TabletDedusterVacuumCalc := TRUE;
END_FUNCTION
