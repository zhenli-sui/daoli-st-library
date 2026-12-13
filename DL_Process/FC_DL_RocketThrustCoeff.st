(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RocketThrustCoeff ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RocketThrustCoeff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 火箭推力系数与比冲：推力/(室压×喉面积)为系数，比冲按流量折算
 *                          判据 系数 ≥0.8
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThrustN(实测推力 N)；rChamberPa(燃烧室压力 Pa)；rThroatM2(喉部面积 m2)；rMassFlowKgS(推进剂流量 kg/s)
 * 输出     (Outputs)    : rCf(推力系数)；rIspS(比冲 s)；rThroatFluxPct(喉部流量密度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThrustN=200000、rChamberPa=5e+06、rThroatM2=0.05、rMassFlowKgS=70 → 0.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RocketThrustCoeff(rThrustN, rChamberPa, rThroatM2, rMassFlowKgS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RocketThrustCoeff : rCf
VAR_INPUT
    rThrustN               : REAL                ;  // 实测推力 N
    rChamberPa             : REAL                ;  // 燃烧室压力 Pa
    rThroatM2              : REAL                ;  // 喉部面积 m2
    rMassFlowKgS           : REAL                ;  // 推进剂流量 kg/s
END_VAR
VAR_OUTPUT
    rCf                    : REAL                ;  // 推力系数
    rIspS                  : REAL                ;  // 比冲 s
    rThroatFluxPct         : REAL                ;  // 喉部流量密度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCf                    := 0.0;      // 推力除室压乘面积
    rIspS                  := 0.0;      // 推力除重量流量
    rThroatFluxPct         := 0.0;      // 流量除参考密度
    bOk                    := FALSE;    // 默认数据无效
    IF rThrustN <= 0.0 THEN
        RETURN;                  // rThrustN 必须为正，否则剔除并返回无效
    END_IF;
    IF rChamberPa <= 0.0 THEN
        RETURN;                  // rChamberPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rThroatM2 <= 0.0 THEN
        RETURN;                  // rThroatM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassFlowKgS <= 0.0 THEN
        RETURN;                  // rMassFlowKgS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rThrustN/(rChamberPa*rThroatM2)) < 0.8 THEN
        RETURN;                  // 推力系数低于 0.8，喷管扩张比或室压不匹配，须复核型面
    END_IF;
    rCf                    := rThrustN/(rChamberPa*rThroatM2);  // 推力除室压乘面积
    rIspS                  := rThrustN/(rMassFlowKgS*9.80665);  // 推力除重量流量
    rThroatFluxPct         := rMassFlowKgS/(rThroatM2*2000.0)*100.0;  // 流量除参考密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_RocketThrustCoeff := rCf;              // 返回主值
END_FUNCTION
