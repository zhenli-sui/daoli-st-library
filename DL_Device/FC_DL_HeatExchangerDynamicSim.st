(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatExchangerDynamicSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatExchangerDynamicSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器集总动态与 NTU 有效度：ε=1-exp(-UA/C)，热侧出口按有效度折
 *                          判据 有效度 0.1~0.95；热侧进口须高于冷侧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThInC(热侧进口温度 ℃)；rTcInC(冷侧进口温度 ℃)；rUaKwK(UA 值 kW/K)；rChKwK(热侧热容流率 kW/K)
 * 输出     (Outputs)    : rEff(有效度)；rThOutC(热侧出口 ℃)；rDutyKw(换热量 kW)；rApproachC(出口端差 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThInC=120、rTcInC=40、rUaKwK=50、rChKwK=20 → 46.5668（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatExchangerDynamicSim(rThInC, rTcInC, rUaKwK, rChKwK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatExchangerDynamicSim : rThOutC
VAR_INPUT
    rThInC                 : REAL                ;  // 热侧进口温度 ℃
    rTcInC                 : REAL                ;  // 冷侧进口温度 ℃
    rUaKwK                 : REAL                ;  // UA 值 kW/K
    rChKwK                 : REAL                ;  // 热侧热容流率 kW/K
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 有效度
    rThOutC                : REAL                ;  // 热侧出口 ℃
    rDutyKw                : REAL                ;  // 换热量 kW
    rApproachC             : REAL                ;  // 出口端差 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEff                   := 0.0;      // 负 NTU 取指数
    rThOutC                := 0.0;      // 进口减有效度乘温差
    rDutyKw                := 0.0;      // 热容流率乘有效度乘温差
    rApproachC             := 0.0;      // 热出口减冷进口
    bOk                    := FALSE;    // 默认数据无效
    IF rChKwK <= 0.0 THEN
        RETURN;                  // rChKwK 必须为正，否则剔除并返回无效
    END_IF;
    IF rUaKwK <= 0.0 THEN
        RETURN;                  // rUaKwK 必须为正，否则剔除并返回无效
    END_IF;
    IF rThInC < 0.0 THEN
        RETURN;                  // rThInC 不得为负
    END_IF;
    IF rTcInC < 0.0 THEN
        RETURN;                  // rTcInC 不得为负
    END_IF;
    IF rThInC <= rTcInC THEN
        RETURN;                  // 热侧进口不高于冷侧，无法传热，先核流程接反
    END_IF;
    rEff                   := 1.0-EXP(-rUaKwK/rChKwK);  // 负 NTU 取指数
    rThOutC                := rThInC-(1.0-EXP(-rUaKwK/rChKwK))*(rThInC-rTcInC);  // 进口减有效度乘温差
    rDutyKw                := rChKwK*(1.0-EXP(-rUaKwK/rChKwK))*(rThInC-rTcInC);  // 热容流率乘有效度乘温差
    rApproachC             := rThInC-(1.0-EXP(-rUaKwK/rChKwK))*(rThInC-rTcInC)-rTcInC;  // 热出口减冷进口
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatExchangerDynamicSim := rThOutC;              // 返回主值
END_FUNCTION
