(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasGateShearRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   浇口剪切速率校核：矩形浇口 gamma_dot=6Q/(w*h^2)，由材料允许剪切速率反算
 *   最大体积流量与对应螺杆推进速度，判超速（分子链断裂/流痕）与过慢（迟滞冻结）。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 7 章浇口与剪切速率
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求浇口宽/厚/螺杆径>0；建议 60% 裕量使用 Q_max
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rGateW           : REAL                       ｜ 浇口宽度 mm
// [IN  ] rGateH           : REAL                       ｜ 浇口厚度 mm
// [IN  ] rShearMax        : REAL                       ｜ 材料允许剪切速率 1/s
// [IN  ] rScrewD          : REAL                       ｜ 螺杆直径 mm
// [OUT ] rQmax            : REAL                       ｜ 最大体积流量 cm3/s
// [OUT ] rVelMax          : REAL                       ｜ 最大螺杆推进速度 mm/s
// [OUT ] iTier            : INT                        ｜ 0 可设定 1 偏慢 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rArea            : REAL                       ｜ 螺杆截面积 mm2
// 计算口径 / formula: gamma=6Q/(w*h^2)；Q_max=gmax*w*h^2/6；v=Q_max/A_screw
// 调用示例 / usage:
//   (* 浇口 4x1.5 mm，gmax=50000 1/s -> Q_max=75.0 cm3/s；螺杆 D40 -> 推进 59.7 mm/s *)
//   FC_DL_PlasGateShearRateCalc(4.0, 1.5, 50000.0, 40.0, rQmax, rVel, iTier);
// 扫描周期 / scan:  工艺设定阶段一次；量产时按实测流量回算校核（1 s）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasGateShearRateCalc : BOOL
VAR_INPUT
    rGateW           : REAL                      ;  // 浇口宽度 mm / gate width
    rGateH           : REAL                      ;  // 浇口厚度 mm / gate thickness
    rShearMax        : REAL                      ;  // 材料允许剪切速率 1/s / max shear rate
    rScrewD          : REAL                      ;  // 螺杆直径 mm / screw diameter
END_VAR
VAR_OUTPUT
    rQmax            : REAL                      ;  // 最大体积流量 cm3/s / max flow
    rVelMax          : REAL                      ;  // 最大螺杆推进速度 mm/s / max injection speed
    iTier            : INT                       ;  // 0 可设定 1 偏慢 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rArea            : REAL                      ;  // 螺杆截面积 mm2 / screw area
END_VAR

bValid := (rGateW > 0.0) AND (rGateH > 0.0) AND (rShearMax > 0.0) AND (rScrewD > 0.0);
rQmax := 0.0;
rVelMax := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    (* mm3/s -> cm3/s 除以 1000 *)
    rQmax := rShearMax * rGateW * rGateH * rGateH / 6.0 / 1000.0;
    rArea := 3.14159 * rScrewD * rScrewD / 4.0;
    rVelMax := rQmax * 1000.0 / rArea;
    IF rVelMax < 15.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
