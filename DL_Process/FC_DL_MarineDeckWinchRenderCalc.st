(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineDeckWinchRenderCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·甲板机械
 * 功能 (Function)       :
 *   甲板绞车收放索长：按卷筒分层缠绕的螺旋线长度积分。
 *     L = π·n·(D + n·t)    D=卷筒裸径 m，t=每层径向增量 m，n=总圈数
 *   为什么不能按 L=π·D·n 算：多层缠绕时第 10 层实际直径已是裸径的 1.5~2 倍，
 *   按裸径算会少记 30% 以上放出量，导致锚泊放出长度不足而抓底失败。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 只算几何长度，不含打滑与弹性伸长；n 为累计圈数（含小数）
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDrumDia       : REAL                     ｜ 卷筒裸径 m（0.2..2.0）
// [IN  ] fLayerThick    : REAL                     ｜ 每层径向增量 m（0.008..0.05）
// [IN  ] fTurns         : REAL                     ｜ 累计圈数（0..200）
// [IN  ] fMaxLen        : REAL                     ｜ 卷筒容绳上限 m（1..500）
// [OUT ] fPayOutLen     : REAL                     ｜ 放出索长 m
// [OUT ] fAvgDia        : REAL                     ｜ 平均缠绕直径 m
// [OUT ] bOk            : BOOL                     ｜ 未超容绳上限
// [LOC ] fN             : REAL                     ｜ 限幅后圈数
// 计算口径 / formula:
//   L = π·n·(D + n·t)；平均直径 = D + n·t
// 调用示例 / usage:
//   r := FC_DL_MarineDeckWinchRenderCalc(fDrumDia := 0.4, fLayerThick := 0.012, fTurns := 12.0,
//                fMaxLen := 25.0, fPayOutLen => 20.5083, fAvgDia => 0.544,
//                bOk => TRUE);
//   // 12 圈、裸径 0.4 m、层厚 12 mm → 放出 20.51 m → fPayOutLen=20.5083；fAvgDia=0.544；bOk=TRUE
// 扫描周期 / scan:  事件触发（每次收放动作结束后调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineDeckWinchRenderCalc : BOOL
VAR_INPUT
    fDrumDia       : REAL                      ;  // 卷筒裸径 m（0.2..2.0） / bare drum dia
    fLayerThick    : REAL                      ;  // 每层径向增量 m（0.008..0.05） / radial increment per layer
    fTurns         : REAL                      ;  // 累计圈数（0..200） / total turns
    fMaxLen        : REAL                      ;  // 卷筒容绳上限 m（1..500） / max rope capacity
END_VAR
VAR_OUTPUT
    fPayOutLen     : REAL                      ;  // 放出索长 m / paid out length
    fAvgDia        : REAL                      ;  // 平均缠绕直径 m / mean wrap diameter
    bOk            : BOOL                      ;  // 未超容绳上限 / within capacity
END_VAR
VAR
    fN             : REAL                      ;  // 限幅后圈数 / clamped turns
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fN := fTurns;
IF fN < 0.0 THEN fN := 0.0; END_IF;
IF fN > 200.0 THEN fN := 200.0; END_IF;

// 平均直径 = 裸径 + 圈数×层厚
fAvgDia := fDrumDia + fN * fLayerThick;

// 螺旋线长度 = π·n·平均直径
fPayOutLen := 3.14159265 * fN * fAvgDia;

bOk := fPayOutLen <= fMaxLen;
FC_DL_MarineDeckWinchRenderCalc := bOk;
END_FUNCTION
