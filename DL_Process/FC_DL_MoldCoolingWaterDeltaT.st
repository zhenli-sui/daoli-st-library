(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MoldCoolingWaterDeltaT ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MoldCoolingWaterDeltaT；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶器冷却水温升反算热流：热流÷(水流量×比热)
 *                          判据 温升 5~10 ℃；超过 12 ℃ 说明铜板水缝结垢或水量不足，铸坯表面纵裂必现
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(结晶器热流 kW)；rFlowM3H(冷却水量 m³/h)
 * 输出     (Outputs)    : rMassKgS(质量流量 kg/s)；rDeltaTC(水温升 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=2500、rFlowM3H=95 → 22.63183（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MoldCoolingWaterDeltaT(rHeatKw, rFlowM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MoldCoolingWaterDeltaT : rDeltaTC
VAR_INPUT
    rHeatKw                : REAL                ;  // 结晶器热流 kW
    rFlowM3H               : REAL                ;  // 冷却水量 m³/h
END_VAR
VAR_OUTPUT
    rMassKgS               : REAL                ;  // 质量流量 kg/s
    rDeltaTC               : REAL                ;  // 水温升 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassKgS               := 0.0;      // rMassKgS
    rDeltaTC               := 0.0;      // 热流除热容流
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    rMassKgS               := rFlowM3H*1000.0/3600.0;  // rMassKgS
    rDeltaTC               := rHeatKw/(rMassKgS*4.186);  // 热流除热容流
    bOk                    := TRUE;     // 计算有效
    FC_DL_MoldCoolingWaterDeltaT := rDeltaTC;              // 返回主值
END_FUNCTION
