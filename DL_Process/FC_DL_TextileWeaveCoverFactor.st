(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileWeaveCoverFactor
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（织物结构）
 * 功能 (Function)       : 织物盖覆系数（Pierce cover factor）核算。纱线直径按 d(mm)=0.037√tex
 *                         估算（棉纱经验系数），经/纬向盖覆分别为 d×密度，总盖覆按两向
 *                         独立遮挡合并 C = Cw + Cf − Cw·Cf，不能直接相加（相加会超过 1）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Pierce 盖覆系数理论（J. Text. Inst. 1937）
 *                         与棉纱直径经验式 d=0.037√tex；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；SQRT 为标准函数。
 * 接口约定 (Contract)   : 密度为根/10cm（织物常规标注），内部换算为根/cm；tex 为纱线线密度。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWarpTex     : REAL ｜ 经纱线密度 tex
// [IN   ] rWeftTex     : REAL ｜ 纬纱线密度 tex
// [IN   ] rWarpPer10cm : REAL ｜ 经密 根/10cm
// [IN   ] rWeftPer10cm : REAL ｜ 纬密 根/10cm
// [OUT  ] rWarpDiaMm   : REAL ｜ 经纱直径 mm
// [OUT  ] rWeftDiaMm   : REAL ｜ 纬纱直径 mm
// [OUT  ] rCoverWarp   : REAL ｜ 经向盖覆 0~1
// [OUT  ] rCoverWeft   : REAL ｜ 纬向盖覆 0~1
// [OUT  ] rCoverTotal  : REAL ｜ 总盖覆 0~1
// [OUT  ] nWeaveClass  : INT  ｜ 0 稀疏 1 常规 2 紧密 3 过密
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 总盖覆       : REAL
// 计算口径 / formula: d = 0.037·√tex；Cw = d·P(cm)/10；C = Cw+Cf−Cw·Cf
// 调用示例 / usage:
//   rC := FC_DL_TextileWeaveCoverFactor(rWarpTex := 14.6, rWeftTex := 14.6,
//   rWarpPer10cm := 524.0, rWeftPer10cm := 283.0, rWarpDiaMm => rDw,
//   rWeftDiaMm => rDf, rCoverWarp => rCw, rCoverWeft => rCf, rCoverTotal => rC,
//   nWeaveClass => nWc, bBad => bB);
// 扫描周期 / scan:  事件触发（品种切换或工艺核算）
// 运行环境 / env:   IEC 61131-3 标准 ST；盖覆结果钳 0~1，超 1 判过密
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileWeaveCoverFactor : REAL
VAR_INPUT
    rWarpTex     : REAL;   // 经纱线密度 [tex] / Warp linear density [tex]
    rWeftTex     : REAL;   // 纬纱线密度 [tex] / Weft linear density [tex]
    rWarpPer10cm : REAL;   // 经密 [ends/10cm] / Warp density [ends/10cm]
    rWeftPer10cm : REAL;   // 纬密 [picks/10cm] / Weft density [picks/10cm]
END_VAR
VAR_OUTPUT
    rWarpDiaMm   : REAL;   // 经纱直径 [mm] / Warp yarn diameter [mm]
    rWeftDiaMm   : REAL;   // 纬纱直径 [mm] / Weft yarn diameter [mm]
    rCoverWarp   : REAL;   // 经向盖覆 [-] / Warp cover [-]
    rCoverWeft   : REAL;   // 纬向盖覆 [-] / Weft cover [-]
    rCoverTotal  : REAL;   // 总盖覆 [-] / Total cover [-]
    nWeaveClass  : INT;    // 结构分级 / Weave class
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rCw : REAL;            // 经向盖覆中间量 [-] / Warp cover intermediate
    rCf : REAL;            // 纬向盖覆中间量 [-] / Weft cover intermediate
END_VAR
VAR CONSTANT
    DL_K   : REAL := 0.037;      // 棉纱直径系数 [mm/√tex] / Cotton diameter coefficient
    DL_BIG : REAL := 1.0E12;     // 非有限值闸 [-] / Finiteness gate
END_VAR

FC_DL_TextileWeaveCoverFactor := 0.0;
rWarpDiaMm := 0.0;
rWeftDiaMm := 0.0;
rCoverWarp := 0.0;
rCoverWeft := 0.0;
rCoverTotal := 0.0;
nWeaveClass := 0;
bBad := FALSE;

IF NOT (rWarpTex > -DL_BIG AND rWarpTex < DL_BIG)
   OR NOT (rWeftTex > -DL_BIG AND rWeftTex < DL_BIG)
   OR NOT (rWarpPer10cm > -DL_BIG AND rWarpPer10cm < DL_BIG)
   OR NOT (rWeftPer10cm > -DL_BIG AND rWeftPer10cm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rWarpTex <= 0.0) OR (rWeftTex <= 0.0)
   OR (rWarpPer10cm <= 0.0) OR (rWeftPer10cm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rWarpDiaMm := DL_K * SQRT(rWarpTex);
rWeftDiaMm := DL_K * SQRT(rWeftTex);

// 密度 根/10cm → 根/cm 除以 10；直径 mm 与间距 cm 相比需再除以 10（1 cm = 10 mm）
rCw := rWarpDiaMm * (rWarpPer10cm / 10.0) / 10.0;
rCf := rWeftDiaMm * (rWeftPer10cm / 10.0) / 10.0;

IF rCw > 1.0 THEN
    rCw := 1.0;
END_IF;
IF rCf > 1.0 THEN
    rCf := 1.0;
END_IF;

rCoverWarp := rCw;
rCoverWeft := rCf;

// 两向独立遮挡合并：并集概率，不是简单相加
rCoverTotal := rCw + rCf - rCw * rCf;
IF rCoverTotal > 1.0 THEN
    rCoverTotal := 1.0;
END_IF;

IF rCoverTotal < 0.55 THEN
    nWeaveClass := 0;        // 稀疏（纱布类）
ELSIF rCoverTotal < 0.80 THEN
    nWeaveClass := 1;        // 常规服用
ELSIF rCoverTotal < 0.95 THEN
    nWeaveClass := 2;        // 紧密（防羽、帆布）
ELSE
    nWeaveClass := 3;        // 过密，织造打纬困难
END_IF;

FC_DL_TextileWeaveCoverFactor := rCoverTotal;
END_FUNCTION
