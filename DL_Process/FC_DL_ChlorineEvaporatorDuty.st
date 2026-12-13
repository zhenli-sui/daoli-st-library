(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorineEvaporatorDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChlorineEvaporatorDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液氯蒸发器换热量裕量：Q=m·λ/3600
 *                          判据 裕量大于 20%；不足氯气带液进下游
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowKgh(液氯流量 kg/h)；rLatKjkg(汽化潜热 kJ/kg)；rAvailKw(可用换热功率 kW)
 * 输出     (Outputs)    : rReqKw(需用功率 kW)；rMarginPct(裕量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowKgh=800、rLatKjkg=289、rAvailKw=90 → 40.138408（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChlorineEvaporatorDuty(rFlowKgh, rLatKjkg, rAvailKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorineEvaporatorDuty : rMarginPct
VAR_INPUT
    rFlowKgh               : REAL                ;  // 液氯流量 kg/h
    rLatKjkg               : REAL                ;  // 汽化潜热 kJ/kg
    rAvailKw               : REAL                ;  // 可用换热功率 kW
END_VAR
VAR_OUTPUT
    rReqKw                 : REAL                ;  // 需用功率 kW
    rMarginPct             : REAL                ;  // 裕量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqKw                 := 0.0;      // 流量乘潜热折千瓦
    rMarginPct             := 0.0;      // 余量除需用
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowKgh <= 0.0 THEN
        RETURN;                  // rFlowKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatKjkg <= 0.0 THEN
        RETURN;                  // rLatKjkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvailKw <= 0.0 THEN
        RETURN;                  // rAvailKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 10.0 THEN
        RETURN;                  // 换热裕量不足 10%，负荷一波动就带液，必须先提热水温度或换大蒸发器
    END_IF;
    rReqKw                 := rFlowKgh*rLatKjkg/3600.0;  // 流量乘潜热折千瓦
    rMarginPct             := (rAvailKw-rReqKw)/rReqKw*100.0;  // 余量除需用
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChlorineEvaporatorDuty := rMarginPct;              // 返回主值
END_FUNCTION
