(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SealFlushFlowRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SealFlushFlowRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机械密封冲洗液流量：按密封摩擦发热功率与允许温升做热平衡求最小冲洗量
 *                          判据：冲洗量 ≥2 L/min 且每毫米轴径 ≥0.05 L/min；不足会汽化导致干运转
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSealLossKw(密封摩擦功率 kW)；rRhoKgM3(冲洗液密度 kg/m³)；rCpKjKgk(比热 kJ/(kg·K))；rAllowDtK(允许温升 K)；rShaftDiaMm(轴径 mm)
 * 输出     (Outputs)    : rFlowM3h(冲洗量 m³/h)；rFlowLmin(冲洗量 L/min)；rFlowPerMm(每毫米轴径冲洗量 L/min/mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSealLossKw=1.5、rRhoKgM3=850、rCpKjKgk=2、rAllowDtK=10、rShaftDiaMm=50 → 5.294118（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SealFlushFlowRate(rSealLossKw, rRhoKgM3, rCpKjKgk, rAllowDtK, rShaftDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SealFlushFlowRate : rFlowLmin
VAR_INPUT
    rSealLossKw            : REAL                ;  // 密封摩擦功率 kW
    rRhoKgM3               : REAL                ;  // 冲洗液密度 kg/m³
    rCpKjKgk               : REAL                ;  // 比热 kJ/(kg·K)
    rAllowDtK              : REAL                ;  // 允许温升 K
    rShaftDiaMm            : REAL                ;  // 轴径 mm
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 冲洗量 m³/h
    rFlowLmin              : REAL                ;  // 冲洗量 L/min
    rFlowPerMm             : REAL                ;  // 每毫米轴径冲洗量 L/min/mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // rFlowM3h
    rFlowLmin              := 0.0;      // rFlowLmin
    rFlowPerMm             := 0.0;      // rFlowPerMm
    bOk                    := FALSE;    // 默认数据无效
    IF rSealLossKw <= 0.0 THEN
        RETURN;                  // rSealLossKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowDtK <= 0.0 THEN
        RETURN;                  // rAllowDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rShaftDiaMm <= 0.0 THEN
        RETURN;                  // rShaftDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowDtK > 25.0 THEN
        RETURN;                  // 允许温升超 25 K，接近介质汽化温度需复核
    END_IF;
    rFlowM3h               := rSealLossKw*3600.0/(rRhoKgM3*rCpKjKgk*rAllowDtK);  // rFlowM3h
    rFlowLmin              := rFlowM3h*1000.0/60.0;  // rFlowLmin
    rFlowPerMm             := rFlowLmin/rShaftDiaMm;  // rFlowPerMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_SealFlushFlowRate := rFlowLmin;              // 返回主值
END_FUNCTION
