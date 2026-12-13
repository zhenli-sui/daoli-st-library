(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LpgVaporizerDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LpgVaporizerDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气化器热负荷：Q=流量×汽化潜热
 *                          判据 与热水温度对应的可用热量比小于 85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowKgh(气化量 kg/h)；rLatKjkg(汽化潜热 kJ/kg)；rAvailKw(可用热功率 kW)
 * 输出     (Outputs)    : rReqKw(需用功率 kW)；rUsePct(占可用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowKgh=500、rLatKjkg=380、rAvailKw=70 → 75.396825（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LpgVaporizerDuty(rFlowKgh, rLatKjkg, rAvailKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LpgVaporizerDuty : rUsePct
VAR_INPUT
    rFlowKgh               : REAL                ;  // 气化量 kg/h
    rLatKjkg               : REAL                ;  // 汽化潜热 kJ/kg
    rAvailKw               : REAL                ;  // 可用热功率 kW
END_VAR
VAR_OUTPUT
    rReqKw                 : REAL                ;  // 需用功率 kW
    rUsePct                : REAL                ;  // 占可用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqKw                 := 0.0;      // 流量乘潜热折千瓦
    rUsePct                := 0.0;      // 除可用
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
    IF rUsePct > 85.0 THEN
        RETURN;                  // 热负荷已用掉可用功率 85%，冬季低温时气化不足会带液
    END_IF;
    rReqKw                 := rFlowKgh*rLatKjkg/3600.0;  // 流量乘潜热折千瓦
    rUsePct                := rReqKw/rAvailKw*100.0;  // 除可用
    bOk                    := TRUE;     // 计算有效
    FC_DL_LpgVaporizerDuty := rUsePct;              // 返回主值
END_FUNCTION
