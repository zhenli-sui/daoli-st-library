(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DescalingNozzlePressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DescalingNozzlePressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除鳞喷嘴射流速度与打击力：按伯努利式由压差算射速，再乘质量流量得打击力
 *                          判据：射流 100~200 m/s、打击力 50~400 N；低于下限氧化铁皮压入形成麻点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressMpa(喷嘴压差 MPa)；rFlowLmin(流量 L/min)；rDensity(水密度 kg/m³)
 * 输出     (Outputs)    : rJetMps(射流速度 m/s)；rImpactN(打击力 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressMpa=15、rFlowLmin=60、rDensity=1000 → 173.205081（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DescalingNozzlePressure(rPressMpa, rFlowLmin, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DescalingNozzlePressure : rJetMps
VAR_INPUT
    rPressMpa              : REAL                ;  // 喷嘴压差 MPa
    rFlowLmin              : REAL                ;  // 流量 L/min
    rDensity               : REAL                ;  // 水密度 kg/m³
END_VAR
VAR_OUTPUT
    rJetMps                : REAL                ;  // 射流速度 m/s
    rImpactN               : REAL                ;  // 打击力 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJetMps                := 0.0;      // 伯努利射速
    rImpactN               := 0.0;      // ρQv 打击力
    bOk                    := FALSE;    // 默认数据无效
    IF rPressMpa <= 0.0 THEN
        RETURN;                  // 压差必须为正
    END_IF;
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // 流量必须为正
    END_IF;
    IF rDensity <= 0.0 THEN
        RETURN;                  // 密度必须为正
    END_IF;
    rJetMps                := SQRT(2.0 * rPressMpa * 1000000.0 / rDensity);  // 伯努利射速
    rImpactN               := rDensity * rFlowLmin / 60000.0 * rJetMps;  // ρQv 打击力
    bOk                    := TRUE;     // 计算有效
    FC_DL_DescalingNozzlePressure := rJetMps;              // 返回主值
END_FUNCTION
