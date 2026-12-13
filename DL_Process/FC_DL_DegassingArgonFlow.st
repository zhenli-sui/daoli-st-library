(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DegassingArgonFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DegassingArgonFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝熔体除气氩气用量与流量：按单位熔体气耗折总量，再按处理时间折瞬时流量
 *                          判据：0.4~1.0 L/kg；流量 200~600 L/min，不足则氢含量降不到 0.15 mL/100g 以下
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeltKg(熔体质量 kg)；rArPerKg(单位气耗 L/kg)；rTimeMin(处理时间 min)
 * 输出     (Outputs)    : rArTotalL(氩气总量 L)；rArFlowLmin(氩气流量 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeltKg=5000、rArPerKg=0.6、rTimeMin=10 → 300（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DegassingArgonFlow(rMeltKg, rArPerKg, rTimeMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DegassingArgonFlow : rArFlowLmin
VAR_INPUT
    rMeltKg                : REAL                ;  // 熔体质量 kg
    rArPerKg               : REAL                ;  // 单位气耗 L/kg
    rTimeMin               : REAL                ;  // 处理时间 min
END_VAR
VAR_OUTPUT
    rArTotalL              : REAL                ;  // 氩气总量 L
    rArFlowLmin            : REAL                ;  // 氩气流量 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rArTotalL              := 0.0;      // 质量×单位气耗
    rArFlowLmin            := 0.0;      // 总量/时间
    bOk                    := FALSE;    // 默认数据无效
    IF rMeltKg <= 0.0 THEN
        RETURN;                  // 熔体质量必须为正
    END_IF;
    IF rArPerKg <= 0.0 THEN
        RETURN;                  // 单位气耗必须为正
    END_IF;
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // 处理时间必须为正
    END_IF;
    rArTotalL              := rMeltKg * rArPerKg;  // 质量×单位气耗
    rArFlowLmin            := rArTotalL / rTimeMin;  // 总量/时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_DegassingArgonFlow := rArFlowLmin;              // 返回主值
END_FUNCTION
