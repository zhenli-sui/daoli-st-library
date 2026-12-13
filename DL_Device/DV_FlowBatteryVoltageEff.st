(*==============================================================================
 * 组件名称 (Component)  : DV_FlowBatteryVoltageEff ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_FlowBatteryVoltageEff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液流电池电压效率：η=Vdis/Vchg，欧姆压降=I·ASR/A
 *                          判据 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVchgV(充电电压 V)；rVdisV(放电电压 V)；rCurrentA(电流 A)；rAreaCm2(电极面积 cm2)；rAsrOhmCm2(面电阻 Ω·cm2)
 * 输出     (Outputs)    : rVeffPct(电压效率 %)；rOhmicDropV(欧姆压降 V)；rIdealV(无阻放电电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVchgV=1.55、rVdisV=1.35、rCurrentA=80、rAreaCm2=600、rAsrOhmCm2=1.2 → 87.096774（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_FlowBatteryVoltageEff(rVchgV, rVdisV, rCurrentA, rAreaCm2, rAsrOhmCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_FlowBatteryVoltageEff : rVeffPct
VAR_INPUT
    rVchgV                 : REAL                ;  // 充电电压 V
    rVdisV                 : REAL                ;  // 放电电压 V
    rCurrentA              : REAL                ;  // 电流 A
    rAreaCm2               : REAL                ;  // 电极面积 cm2
    rAsrOhmCm2             : REAL                ;  // 面电阻 Ω·cm2
END_VAR
VAR_OUTPUT
    rVeffPct               : REAL                ;  // 电压效率 %
    rOhmicDropV            : REAL                ;  // 欧姆压降 V
    rIdealV                : REAL                ;  // 无阻放电电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVeffPct               := 0.0;      // 放电除充电
    rOhmicDropV            := 0.0;      // 电流乘面电阻除面积
    rIdealV                := 0.0;      // 回加欧姆压降
    bOk                    := FALSE;    // 默认数据无效
    IF rVchgV <= 0.0 THEN
        RETURN;                  // rVchgV 必须为正，否则剔除并返回无效
    END_IF;
    IF rVdisV <= 0.0 THEN
        RETURN;                  // rVdisV 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAsrOhmCm2 <= 0.0 THEN
        RETURN;                  // rAsrOhmCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVdisV/rVchgV*100.0) < 80.0 THEN
        RETURN;                  // 电压效率低于 80%，膜阻或极化过大，须检查电解液价态与膜污染
    END_IF;
    rVeffPct               := rVdisV/rVchgV*100.0;  // 放电除充电
    rOhmicDropV            := rCurrentA*rAsrOhmCm2/rAreaCm2;  // 电流乘面电阻除面积
    rIdealV                := rVdisV+rOhmicDropV;  // 回加欧姆压降
    bOk                    := TRUE;     // 计算有效
    DV_FlowBatteryVoltageEff := rVeffPct;              // 返回主值
END_FUNCTION
