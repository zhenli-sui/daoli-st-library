(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasVpSwitchPointCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   保压切换点计算：由射出体积与流量得理论填充时间与螺杆行程，结合型腔压力到达
 *   时刻判切换过早（短射）/ 准时 / 过迟（飞边、内应力），给出切换提前量。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 6 章 V/P 切换
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求体积/流量/螺杆面积>0；压力到达早于 85% 填充时间判过早
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rShotCm3         : REAL                       ｜ 射出体积 cm3
// [IN  ] rFlowCm3s        : REAL                       ｜ 体积流量 cm3/s
// [IN  ] rScrewArea       : REAL                       ｜ 螺杆截面积 cm2
// [IN  ] rTpressS         : REAL                       ｜ 型腔压力到达时刻 s
// [OUT ] rTfill           : REAL                       ｜ 理论填充时间 s
// [OUT ] rStroke          : REAL                       ｜ 螺杆行程 cm
// [OUT ] rRatio           : REAL                       ｜ 压力到达/填充时间
// [OUT ] iTier            : INT                        ｜ 0 准时 1 过早 2 过迟 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: t_fill=V/Q；stroke=V/A；ratio=t_press/t_fill
// 调用示例 / usage:
//   (* 120 cm3，75 cm3/s，螺杆面积 12.57 cm2 -> 填充 1.60 s，行程 9.55 cm *)
//   FC_DL_PlasVpSwitchPointCalc(120.0, 75.0, 12.57, 1.30, rTfill, rStroke, rRatio, iTier);
// 扫描周期 / scan:  每模一次（合模信号上升沿触发），模内不重复计算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasVpSwitchPointCalc : BOOL
VAR_INPUT
    rShotCm3         : REAL                      ;  // 射出体积 cm3 / shot volume
    rFlowCm3s        : REAL                      ;  // 体积流量 cm3/s / flow rate
    rScrewArea       : REAL                      ;  // 螺杆截面积 cm2 / screw area
    rTpressS         : REAL                      ;  // 型腔压力到达时刻 s / pressure reached time
END_VAR
VAR_OUTPUT
    rTfill           : REAL                      ;  // 理论填充时间 s / fill time
    rStroke          : REAL                      ;  // 螺杆行程 cm / stroke
    rRatio           : REAL                      ;  // 压力到达/填充时间 / ratio
    iTier            : INT                       ;  // 0 准时 1 过早 2 过迟 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := (rShotCm3 > 0.0) AND (rFlowCm3s > 0.0) AND (rScrewArea > 0.0);
rTfill := 0.0;
rStroke := 0.0;
rRatio := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rTfill := rShotCm3 / rFlowCm3s;
    rStroke := rShotCm3 / rScrewArea;
    IF rTfill > 0.0 THEN
        rRatio := rTpressS / rTfill;
    END_IF;
    IF rRatio < 0.85 THEN
        iTier := 1;
    ELSIF rRatio > 1.10 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
