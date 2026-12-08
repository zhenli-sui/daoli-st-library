(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorWaferBowCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·硅片几何
 * 功能 (Function)       :
 *   硅片弯曲度（bow）与等效曲率半径。
 *     bow = center − edge_mean ；R = d²/(8·bow)
 *   SEMI M1 规定 200 mm 片 bow ≤ 30 µm；超标的片在光刻时焦深不够，
 *   线宽均匀性直接崩。曲率半径比 bow 更直观反映热应力残留程度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : center/edge 为同一母线上三点测量；bow 取绝对值判合格
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCenterUm      : REAL                     ｜ 中心位移 µm（-200..200）
// [IN  ] fEdgeUm        : REAL                     ｜ 边缘位移 µm（-200..200）
// [IN  ] fDiaMm         : REAL                     ｜ 片径 mm（100..300）
// [IN  ] fBowMaxUm      : REAL                     ｜ bow 上限 µm（5..100）
// [OUT ] fBowUm         : REAL                     ｜ 弯曲度 µm
// [OUT ] fRadiusM       : REAL                     ｜ 等效曲率半径 m
// [OUT ] bOk            : BOOL                     ｜ bow 合格
// [LOC ] fAbsBow        : REAL                     ｜ bow 绝对值
// [LOC ] fDm            : REAL                     ｜ 直径 m
// 计算口径 / formula:
//   bow = center − edge_mean；R = d²/(8·bow)
// 调用示例 / usage:
//   r := FC_DL_SemiconductorWaferBowCalc(fCenterUm := 42.0, fEdgeUm := 18.0, fDiaMm := 200.0,
//                fBowMaxUm := 30.0, fBowUm => 24.0, fRadiusM => 208.3333,
//                bOk => TRUE);
//   // 中心 42 / 边缘 18 µm、Ø200 → bow 24 µm，R≈208.3 m，30 µm 上限内不合格 → fBowUm=24.0；fRadiusM=208.3333；bOk=TRUE
// 扫描周期 / scan:  事件触发（每片测量后）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorWaferBowCalc : BOOL
VAR_INPUT
    fCenterUm      : REAL                      ;  // 中心位移 µm（-200..200） / center deflection
    fEdgeUm        : REAL                      ;  // 边缘位移 µm（-200..200） / edge deflection
    fDiaMm         : REAL                      ;  // 片径 mm（100..300） / wafer diameter
    fBowMaxUm      : REAL                      ;  // bow 上限 µm（5..100） / bow limit
END_VAR
VAR_OUTPUT
    fBowUm         : REAL                      ;  // 弯曲度 µm / bow
    fRadiusM       : REAL                      ;  // 等效曲率半径 m / curvature radius
    bOk            : BOOL                      ;  // bow 合格 / bow ok
END_VAR
VAR
    fAbsBow        : REAL                      ;  // bow 绝对值 / abs bow
    fDm            : REAL                      ;  // 直径 m / diameter m
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fBowUm := fCenterUm - fEdgeUm;

fAbsBow := fBowUm;
IF fAbsBow < 0.0 THEN fAbsBow := -fAbsBow; END_IF;

fDm := fDiaMm / 1000.0;
IF fAbsBow > 0.0001 THEN
    // R[m] = (d[m])² / (8 · bow[m])
    fRadiusM := fDm * fDm / (8.0 * fAbsBow / 1000000.0);
ELSE
    fRadiusM := 0.0;
END_IF;

bOk := fAbsBow <= fBowMaxUm;

FC_DL_SemiconductorWaferBowCalc := bOk;
END_FUNCTION
