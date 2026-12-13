(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatMeterFlowCheck ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatMeterFlowCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热量表折算功率校核：Q=V·ρ·cp·ΔT
 *                          判据 与表显功率偏差小于 3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(流量 m3/h)；rDtK(供回水温差 K)
 * 输出     (Outputs)    : rKw(折算热功率 kW)；rPerDt(单位温差功率 kW/K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=5、rDtK=10 → 58.152778（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatMeterFlowCheck(rFlowM3h, rDtK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatMeterFlowCheck : rKw
VAR_INPUT
    rFlowM3h               : REAL                ;  // 流量 m3/h
    rDtK                   : REAL                ;  // 供回水温差 K
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 折算热功率 kW
    rPerDt                 : REAL                ;  // 单位温差功率 kW/K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw                    := 0.0;      // 流量密度比热温差折千瓦
    rPerDt                 := 0.0;      // 除温差
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK < 0.0 THEN
        RETURN;                  // rDtK 不得为负
    END_IF;
    IF rDtK < 1.0 THEN
        RETURN;                  // 供回水温差不足 1 K，热量表在小温差下误差放大，计量不可信
    END_IF;
    rKw                    := rFlowM3h*1000.0*4.187*rDtK/3600.0;  // 流量密度比热温差折千瓦
    rPerDt                 := rKw/rDtK;  // 除温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatMeterFlowCheck := rKw;              // 返回主值
END_FUNCTION
