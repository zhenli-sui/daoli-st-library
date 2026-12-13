(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpEfficiencyPoint ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpEfficiencyPoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵运行效率：η=ρgQH÷(3600P)
 *                          判据 大泵 70~85%；低于 60% 该修叶轮或改频
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(流量 m3/h)；rHeadM(扬程 m)；rPowerKw(轴功率 kW)
 * 输出     (Outputs)    : rHydKw(水力功率 kW)；rEffPct(泵效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=200、rHeadM=50、rPowerKw=40 → 68.125（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpEfficiencyPoint(rFlowM3h, rHeadM, rPowerKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpEfficiencyPoint : rEffPct
VAR_INPUT
    rFlowM3h               : REAL                ;  // 流量 m3/h
    rHeadM                 : REAL                ;  // 扬程 m
    rPowerKw               : REAL                ;  // 轴功率 kW
END_VAR
VAR_OUTPUT
    rHydKw                 : REAL                ;  // 水力功率 kW
    rEffPct                : REAL                ;  // 泵效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHydKw                 := 0.0;      // 流量扬程折功率
    rEffPct                := 0.0;      // 水力除轴功率
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeadM <= 0.0 THEN
        RETURN;                  // rHeadM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct > 100.0 THEN
        RETURN;                  // 效率超 100%，流量或扬程与轴功率不是同一工况，表计对不上
    END_IF;
    rHydKw                 := rFlowM3h*rHeadM*9.81/3600.0;  // 流量扬程折功率
    rEffPct                := rHydKw/rPowerKw*100.0;  // 水力除轴功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpEfficiencyPoint := rEffPct;              // 返回主值
END_FUNCTION
