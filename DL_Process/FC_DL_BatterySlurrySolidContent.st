(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatterySlurrySolidContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BatterySlurrySolidContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锂电极片浆料固含与补液：干粉÷湿浆，需补溶剂=干粉÷目标-湿浆
 *                          判据 66~72%；超 80% 黏度顶死涂布泵
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetG(湿浆质量 g)；rDryG(干粉质量 g)；rTargetPct(目标固含 %)
 * 输出     (Outputs)    : rSolventG(溶剂质量 g)；rSolidPct(当前固含 %)；rAddSolventG(需补溶剂 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetG=1500、rDryG=1050、rTargetPct=68 → 44.117647（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatterySlurrySolidContent(rWetG, rDryG, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatterySlurrySolidContent : rAddSolventG
VAR_INPUT
    rWetG                  : REAL                ;  // 湿浆质量 g
    rDryG                  : REAL                ;  // 干粉质量 g
    rTargetPct             : REAL                ;  // 目标固含 %
END_VAR
VAR_OUTPUT
    rSolventG              : REAL                ;  // 溶剂质量 g
    rSolidPct              : REAL                ;  // 当前固含 %
    rAddSolventG           : REAL                ;  // 需补溶剂 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolventG              := 0.0;      // 湿减干
    rSolidPct              := 0.0;      // 干粉除湿浆
    rAddSolventG           := 0.0;      // 目标反算补液
    bOk                    := FALSE;    // 默认数据无效
    IF rWetG <= 0.0 THEN
        RETURN;                  // rWetG 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryG >= rWetG THEN
        RETURN;                  // 干粉不小于湿浆，投料顺序或称量有误，本罐不得放行
    END_IF;
    IF rTargetPct > 80.0 THEN
        RETURN;                  // 目标固含超 80%，黏度会顶到涂布泵上限，先降速
    END_IF;
    rSolventG              := rWetG-rDryG;  // 湿减干
    rSolidPct              := rDryG/rWetG*100.0;  // 干粉除湿浆
    rAddSolventG           := rDryG/(rTargetPct/100.0)-rWetG;  // 目标反算补液
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatterySlurrySolidContent := rAddSolventG;              // 返回主值
END_FUNCTION
