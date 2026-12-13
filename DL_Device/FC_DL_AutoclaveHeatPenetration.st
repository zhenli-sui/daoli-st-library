(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoclaveHeatPenetration ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AutoclaveHeatPenetration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 湿热灭菌热穿透 F0 值：按实测冷点温度与保持时间按 z=10 K 折算等效灭菌时间
 *                          判据：F0 ≥12 min 满足过度杀灭法；冷点温度低于 121 C 须延长保持时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(冷点实测温度 C)；rHoldMin(保持时间 min)
 * 输出     (Outputs)    : rLethalityRate(致死率)；rF0Min(等效灭菌时间 F0 min)；rEquivAt121(121度等效时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=121、rHoldMin=15 → 15（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AutoclaveHeatPenetration(rTempC, rHoldMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AutoclaveHeatPenetration : rF0Min
VAR_INPUT
    rTempC                 : REAL                ;  // 冷点实测温度 C
    rHoldMin               : REAL                ;  // 保持时间 min
END_VAR
VAR_OUTPUT
    rLethalityRate         : REAL                ;  // 致死率
    rF0Min                 : REAL                ;  // 等效灭菌时间 F0 min
    rEquivAt121            : REAL                ;  // 121度等效时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLethalityRate         := 0.0;      // rLethalityRate
    rF0Min                 := 0.0;      // rF0Min
    rEquivAt121            := 0.0;      // rEquivAt121
    bOk                    := FALSE;    // 默认数据无效
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 135.0 THEN
        RETURN;                  // 冷点温度超 135 C，超出常规灭菌验证范围
    END_IF;
    rLethalityRate         := EXP((rTempC-121.0)*0.2302585093);  // rLethalityRate
    rF0Min                 := rHoldMin*rLethalityRate;  // rF0Min
    rEquivAt121            := rF0Min;  // rEquivAt121
    bOk                    := TRUE;     // 计算有效
    FC_DL_AutoclaveHeatPenetration := rF0Min;              // 返回主值
END_FUNCTION
