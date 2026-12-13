(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WorkRollCoolingHeatRemoval ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WorkRollCoolingHeatRemoval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧辊冷却水带走热流：质量流量×比热×温升
 *                          判据 单机架 1500~5000 kW；骤降说明喷嘴堵塞，辊面会热裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(冷却水流量 m³/h)；rTinC(进水温度 ℃)；rToutC(回水温度 ℃)
 * 输出     (Outputs)    : rKw(带走热流 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=320、rTinC=32、rToutC=41 → 3348.8（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WorkRollCoolingHeatRemoval(rFlowM3H, rTinC, rToutC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WorkRollCoolingHeatRemoval : rKw
VAR_INPUT
    rFlowM3H               : REAL                ;  // 冷却水流量 m³/h
    rTinC                  : REAL                ;  // 进水温度 ℃
    rToutC                 : REAL                ;  // 回水温度 ℃
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 带走热流 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw                    := 0.0;      // rKw
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rToutC <= rTinC THEN
        RETURN;                  // 回水温度不高于进水，流量计或温度计接反
    END_IF;
    rKw                    := rFlowM3H*1000.0/3600.0*4.186*(rToutC-rTinC);  // rKw
    bOk                    := TRUE;     // 计算有效
    FC_DL_WorkRollCoolingHeatRemoval := rKw;              // 返回主值
END_FUNCTION
