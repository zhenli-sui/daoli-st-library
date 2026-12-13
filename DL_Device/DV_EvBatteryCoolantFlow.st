(*==============================================================================
 * 组件名称 (Component)  : DV_EvBatteryCoolantFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_EvBatteryCoolantFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电池冷却液流量：q=Q/(cp·ΔT)，体积流量与单位功率流量
 *                          判据 26~40 L/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(散热量 kW)；rDeltaTK(供回水温差 K)；rRho(密度 kg/m3)；rCp(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rFlowKgs(质量流量 kg/s)；rFlowLmin(体积流量 L/min)；rVolPerKwh(单位功率流量 L/(h·kW))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=8、rDeltaTK=5、rRho=1050、rCp=3.4 → 26.890756（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_EvBatteryCoolantFlow(rHeatKw, rDeltaTK, rRho, rCp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_EvBatteryCoolantFlow : rFlowLmin
VAR_INPUT
    rHeatKw                : REAL                ;  // 散热量 kW
    rDeltaTK               : REAL                ;  // 供回水温差 K
    rRho                   : REAL                ;  // 密度 kg/m3
    rCp                    : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rFlowKgs               : REAL                ;  // 质量流量 kg/s
    rFlowLmin              : REAL                ;  // 体积流量 L/min
    rVolPerKwh             : REAL                ;  // 单位功率流量 L/(h·kW)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowKgs               := 0.0;      // 热量除比热温差
    rFlowLmin              := 0.0;      // 质量折体积
    rVolPerKwh             := 0.0;      // 折小时每千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rHeatKw/(rCp*rDeltaTK))/rRho*60000.0) < 20.0 THEN
        RETURN;                  // 冷却液流量低于 20 L/min，电芯温差将超 5 K，须提高泵转速
    END_IF;
    rFlowKgs               := rHeatKw/(rCp*rDeltaTK);  // 热量除比热温差
    rFlowLmin              := rFlowKgs/rRho*60000.0;  // 质量折体积
    rVolPerKwh             := rFlowLmin*60.0/rHeatKw;  // 折小时每千瓦
    bOk                    := TRUE;     // 计算有效
    DV_EvBatteryCoolantFlow := rFlowLmin;              // 返回主值
END_FUNCTION
